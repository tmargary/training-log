import SwiftUI
import TrainingCore

enum MuscleNames {
    static let entries: [(String, String, String)] = [
        ("chest", "Chest", "Կուրծք"), ("shoulders", "Shoulders", "Ուսեր"), ("upperTraps", "Upper traps", "Վերին սեղանաձև մկաններ"),
        ("upperBack", "Upper back", "Մեջքի վերին հատված"), ("lats", "Lats", "Լայնագույն մկաններ"), ("biceps", "Biceps", "Բիցեպս"),
        ("triceps", "Triceps", "Տրիցեպս"), ("forearms", "Forearms", "Նախաբազուկներ"), ("core", "Core", "Կորիզ"),
        ("lowerBack", "Lower back", "Գոտկատեղ"), ("glutes", "Glutes", "Հետույք"), ("quads", "Quads", "Քառագլուխ"),
        ("hamstrings", "Hamstrings", "Ազդրի հետև"), ("adductors", "Adductors", "Առբերիչ մկաններ"), ("calves", "Calves", "Սրունք")
    ]
    static let order = entries.map(\.0)
    static func name(_ id: String, _ language: TrainingLanguage) -> String {
        guard let row = entries.first(where: { $0.0 == id }) else { return id }
        return language.text(row.1, row.2)
    }
}

/// The suggested workout and what it depends on. The start card and the plan screen share it.
@MainActor
@Observable
final class PlanningViewModel {
    var checkIn = WorkoutCheckIn()
    /// Exercises the user left out.
    var removed = Set<String>()
    private(set) var suggestion: WorkoutPlan?
    private(set) var error: String?
    private(set) var isUpdating = false
    private let planner: any WorkoutPlanning
    init(planner: any WorkoutPlanning = SharedWorkoutPlanner()) { self.planner = planner }

    /// The suggestion without the exercises that were left out.
    var plan: WorkoutPlan? { suggestion?.removing(removed) }

    /// Keeps the previous plan while calculating. A cancelled refresh leaves the state to the one that replaced it.
    func refresh(data: TrainingData) async {
        isUpdating = true
        do {
            // Several choices can change quickly one after another.
            if suggestion != nil { try await Task.sleep(for: .milliseconds(150)) }
            let planner = planner, checkIn = checkIn
            let result = try await inBackground { try planner.plan(data: data, checkIn: checkIn, now: Date()) }
            try Task.checkCancellation()
            suggestion = result; error = nil
        } catch {
            guard !Task.isCancelled else { return }
            suggestion = nil; self.error = error.userMessage
        }
        isUpdating = false
    }
}

@MainActor
struct PlanningView: View {
    let store: WorkoutStore
    @Bindable var model: PlanningViewModel
    let language: TrainingLanguage
    let started: () -> Void
    @Environment(\.dismiss) private var dismiss
    private static let times = [20, 30, 45, 60, 75, 90, 120]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let plan = model.plan { hero(plan) }
                checkIn
                if let plan = model.plan {
                    exercises(plan).opacity(model.isUpdating ? 0.5 : 1)
                    explanation(plan)
                } else if let error = model.error { Text(error).foregroundStyle(.red) }
                else { ProgressView().frame(maxWidth: .infinity) }
            }
            .padding(16)
            .motion(Motion.enter, value: model.plan?.items.map(\.id))
            .motion(Motion.enter, value: model.isUpdating)
        }
        .background(Color.screen)
        .safeAreaBar(edge: .bottom) { if let plan = model.plan, !plan.items.isEmpty { startButton(plan) } }
        .navigationTitle(language.text("Today’s workout", "Այսօրվա մարզումը"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            NavigationLink { TrainingPreferencesView(store: store, language: language) } label: {
                Label(language.text("Training preferences", "Մարզման նախընտրություններ"), systemImage: "slider.horizontal.3")
            }
        }
        .refreshesPlan(model, store: store)
    }

    private func startButton(_ plan: WorkoutPlan) -> some View {
        Button {
            guard store.start(plan) else { return }
            // Minimizing the workout later returns to Today instead of the used plan.
            dismiss()
            started()
        } label: {
            WideButtonLabel(title: language.text("Start · ", "Սկսել · ") + language.minutes(plan.minutes), systemImage: "play.fill")
        }
        .buttonStyle(.glassProminent).tint(.prominentFill)
        .disabled(model.isUpdating || store.active != nil).accessibilityIdentifier("start-suggested-workout")
        .padding(.horizontal, 16).padding(.bottom, 8)
    }

    private func hero(_ plan: WorkoutPlan) -> some View {
        let overview = store.focus(of: plan)
        return VStack(alignment: .leading, spacing: 12) {
            AdaptiveRow {
                VStack(alignment: .leading, spacing: 6) {
                    Text(overview.title(language)).font(.title.bold())
                    if let focus = overview.focus(language) { Text(focus) }
                }.frame(maxWidth: .infinity, alignment: .leading)
                MuscleFigures(values: overview.roles, target: 2, language: language, isLabelled: false).frame(width: 150)
            }
            PlanFacts(plan: plan, language: language)
        }.card(highlighted: true)
    }

    private var checkIn: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(language.text("How much time do you have?", "Որքա՞ն ժամանակ ունես")).font(.headline)
                ScrollViewReader { scroll in
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(Self.times, id: \.self) { minutes in
                                ChoiceChip(title: language.minutes(minutes), isSelected: model.checkIn.minutes == minutes) { model.checkIn.minutes = minutes }
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .onAppear { scroll.scrollTo(model.checkIn.minutes, anchor: .center) }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(language.text("How is your energy?", "Ինչպիսի՞ն է էներգիադ")).font(.headline)
                Picker(language.text("Energy", "Էներգիա"), selection: $model.checkIn.energy) {
                    Text(language.text("Low", "Ցածր")).tag("low")
                    Text(language.text("Normal", "Սովորական")).tag("normal")
                    Text(language.text("High", "Բարձր")).tag("high")
                }.pickerStyle(.segmented)
            }
            DisclosureGroup {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    ForEach(MuscleNames.entries, id: \.0) { row in
                        ChoiceChip(title: language.text(row.1, row.2), isSelected: model.checkIn.sore.contains(row.0), fills: true) { toggleSore(row.0) }
                    }
                }.padding(.top, 12)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(language.text("Anything sore?", "Ցավոտ մկաններ կա՞ն")).font(.headline).foregroundStyle(Color.primary)
                    if !model.checkIn.sore.isEmpty {
                        Text(model.checkIn.sore.map { MuscleNames.name($0, language) }.joined(separator: ", ")).font(.subheadline).foregroundStyle(Color.secondaryText)
                    }
                }
            }.accessibilityIdentifier("sore-muscles")
        }.card()
    }

    private func toggleSore(_ muscle: String) {
        var sore = Set(model.checkIn.sore)
        if sore.remove(muscle) == nil { sore.insert(muscle) }
        // Body order keeps equal choices equal, so the plan is not calculated again for them.
        model.checkIn.sore = MuscleNames.order.filter(sore.contains)
    }

    private func exercises(_ plan: WorkoutPlan) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(language.text("Exercises", "Վարժություններ")).font(.headline)
            if plan.items.isEmpty {
                Text(language.text("No suitable exercises for this check-in. Adjust the time or your preferences.", "Այս պայմանների համար համապատասխան վարժություններ չկան։ Փոխիր ժամանակը կամ նախընտրությունները։")).foregroundStyle(Color.secondaryText)
            }
            ForEach(plan.items) { item in
                PlannedExerciseRow(store: store, item: item, language: language) { model.removed.insert(item.id) }
            }
            if !model.removed.isEmpty {
                Button(language.text("Restore removed exercises", "Վերականգնել հեռացվածները"), systemImage: "arrow.uturn.backward") { model.removed = [] }
                    .font(.subheadline)
            }
        }.card()
    }

    private func explanation(_ plan: WorkoutPlan) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 10) {
                Text(language.text("The plan fills gaps from the past 7 days. Primary work earns 1 exposure per workout; assisting work earns 0.5. The goal is 2.",
                                   "Պլանը լրացնում է վերջին 7 օրվա բացերը։ Հիմնական աշխատանքը մեկ մարզման համար տալիս է 1 միավոր, օժանդակ աշխատանքը՝ 0.5։ Նպատակը 2-ն է։"))
                    .foregroundStyle(Color.secondaryText)
                ForEach(MuscleNames.entries, id: \.0) { row in
                    let credit = plan.credits[row.0] ?? 0
                    LabeledContent(language.text(row.1, row.2)) {
                        Text(language.number(credit) + " / 2").monospacedDigit().foregroundStyle(credit >= 2 ? Color.success : .secondaryText)
                    }
                }
                if !plan.deferred.isEmpty {
                    Text(language.text("Not covered in this plan", "Այս պլանում չընդգրկված")).font(.headline).padding(.top, 6)
                    ForEach(plan.deferred, id: \.id) { LabeledContent(MuscleNames.name($0.id, language), value: reason($0.reason)) }
                }
                if !plan.unmapped.isEmpty { Text(language.text("Unclassified exercises", "Չդասակարգված վարժություններ") + ": " + plan.unmapped.joined(separator: ", ")) }
            }.font(.subheadline).padding(.top, 10)
        } label: {
            Text(language.text("Why this workout?", "Ինչո՞ւ այս մարզումը")).font(.headline).foregroundStyle(Color.primary)
        }.card()
    }

    private func reason(_ key: String) -> String {
        switch key {
        case "sore": language.text("Soreness", "Ցավոտություն")
        case "recent": language.text("Recently trained", "Վերջերս մարզված")
        case "equipment": language.text("Equipment", "Սարքավորումներ")
        case "recovery": language.text("Recovery", "Վերականգնում")
        default: language.text("Available time", "Հասանելի ժամանակ")
        }
    }
}

/// One planned exercise with its picture. Tapping it shows the technique.
struct PlannedExerciseRow: View {
    let store: WorkoutStore
    let item: PlannedExercise
    let language: TrainingLanguage
    /// Leaves the exercise out of the plan. Nil where the plan is fixed.
    var remove: (() -> Void)? = nil

    var body: some View {
        let exercise = store.exercise(item.id)
        let name = exercise?.name(language) ?? item.id
        HStack(spacing: 14) {
            NavigationLink {
                if let exercise { ExerciseDetailView(store: store, exercise: exercise, language: language) }
            } label: {
                HStack(spacing: 14) {
                    ExerciseThumbnail(name: store.profiles[item.id]?.frames.first, side: 60)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(name).font(.body.weight(.semibold)).foregroundStyle(Color.primary)
                        Text(language.target(sets: item.sets, low: item.low, high: item.high) + (item.load.map { " · " + language.kilograms($0) } ?? "")).foregroundStyle(Color.primary)
                        Text(language.text("Rest", "Հանգիստ") + " " + language.seconds(item.rest) + (item.rir.map { " · RIR \($0)" } ?? "")).foregroundStyle(Color.secondaryText)
                    }.font(.subheadline).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain).disabled(exercise == nil).accessibilityIdentifier("planned-exercise")
            if let remove {
                Button(language.text("Remove ", "Հեռացնել՝ ") + name, systemImage: "xmark", action: remove)
                    .labelStyle(.iconOnly).font(.footnote.bold()).foregroundStyle(Color.secondaryText)
                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()).buttonStyle(.plain)
            }
        }
    }
}
