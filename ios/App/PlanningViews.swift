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
    var checkIn = WorkoutCheckIn() {
        didSet {
            // The AI's session answers one check-in.
            if checkIn != oldValue { ai = nil; problem = nil }
            // Exchanges belong to the plan they were made for.
            var previous = oldValue
            previous.swaps = checkIn.swaps
            if previous != checkIn, !checkIn.swaps.isEmpty { checkIn.swaps = [:] }
        }
    }
    /// Exercises the user left out.
    var removed = Set<String>()
    enum Creator: Hashable { case algorithm, ai }
    var creator = Creator.algorithm { didSet { removed = [] } }
    /// The groups chosen for today. None means the whole body.
    var focus: [TrainingPreferences.Priority] = [] {
        didSet {
            var changed = checkIn
            changed.targets = focus.isEmpty ? nil : focus.flatMap(\.muscles)
            changed.onlyTargets = focus.isEmpty ? nil : true
            checkIn = changed
            removed = []
        }
    }
    private(set) var ai: (plan: WorkoutPlan, reason: String, data: TrainingData)?
    private(set) var isAsking = false
    private(set) var problem: AIWorkoutModel.Failure?
    private(set) var failed = false
    private(set) var suggestion: WorkoutPlan?
    private(set) var error: String?
    private(set) var isUpdating = false
    private var usualMinutes: Int?
    private let planner: any WorkoutPlanning
    init(planner: any WorkoutPlanning = SharedWorkoutPlanner()) { self.planner = planner }

    /// The suggestion without the exercises that were left out.
    var plan: WorkoutPlan? { (creator == .ai ? ai?.plan : suggestion)?.removing(removed) }
    /// The plan when it has something to train.
    var startablePlan: WorkoutPlan? { plan.flatMap { $0.items.isEmpty ? nil : $0 } }

    /// Back to the usual suggestion, once a session has started.
    func reset() {
        creator = .algorithm
        focus = []
    }

    func createWithAI(data: TrainingData, name: (String) -> String) async {
        isAsking = true
        problem = nil
        failed = false
        defer { isAsking = false }
        var asked = checkIn
        asked.swaps = [:]
        asked.pool = true
        let request = asked, planner = planner
        do {
            let base = try await inBackground { try planner.plan(data: data, checkIn: request, now: Date()) }
            let prompt = AIWorkout.prompt(plan: base, data: data, checkIn: request, name: name)
            let answer = try await AIWorkoutModel.choose(prompt, rules: data.coachingRules)
            removed = []
            ai = (AIWorkout.assemble(picks: answer.picks, from: base, minutes: request.minutes), answer.reason, data)
        } catch let failure as AIWorkoutModel.Failure {
            problem = failure
        } catch {
            failed = true
        }
    }

    func exchange(_ id: String, for other: String) {
        let original = suggestion?.originals?[id] ?? id
        checkIn.swaps[original] = other == original ? nil : other
    }

    /// Begins with the usual workout length. A length chosen for today stays until the usual one changes.
    func adoptUsualMinutes(_ minutes: Int) {
        guard minutes != usualMinutes else { return }
        usualMinutes = minutes
        checkIn.minutes = minutes
    }

    /// Keeps the previous plan while calculating. A cancelled refresh leaves the state to the one that replaced it.
    func refresh(data: TrainingData) async {
        if let ai, ai.data != data { self.ai = nil }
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let plan = model.plan { hero(plan) }
                checkIn
                if let plan = model.plan {
                    exercises(plan).opacity(model.isUpdating ? 0.5 : 1)
                    explanation(plan)
                } else if model.creator == .ai { EmptyView() }
                else if let error = model.error { Text(error).foregroundStyle(.red) }
                else { ProgressView().frame(maxWidth: .infinity) }
                OtherAICard(store: store, language: language)
                OtherAICard(store: store, language: language) {
                    model.reset()
                    dismiss()
                    started()
                }
            }
            .padding(16)
            .motion(Motion.enter, value: model.plan?.items.map(\.id))
            .motion(Motion.enter, value: model.isUpdating)
        }
        .background(Color.screen)
        .startsPlan(model, language: language) { plan in
            guard store.start(plan) else { return }
            model.reset()
            // Minimizing the workout later returns to Today instead of the used plan.
            dismiss()
            started()
        }
        .navigationTitle(language.text("Today’s workout", "Այսօրվա մարզումը"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            NavigationLink { TrainingPreferencesView(store: store, language: language) } label: {
                Label(language.text("Training preferences", "Մարզման նախընտրություններ"), systemImage: "slider.horizontal.3")
            }
        }
        .refreshesPlan(model, store: store)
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
                            ForEach(TrainingPreferences.minuteChoices(including: model.checkIn.minutes), id: \.self) { minutes in
                                ChoiceChip(title: language.minutes(minutes), isSelected: model.checkIn.minutes == minutes) { model.checkIn.minutes = minutes }
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .onAppear { scroll.scrollTo(model.checkIn.minutes, anchor: .center) }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(language.text("How hard today?", "Որքա՞ն ծանր այսօր")).font(.headline)
                Picker(language.text("Effort", "Ծանրություն"), selection: $model.checkIn.energy) {
                    Text(language.text("Easy", "Թեթև")).tag("low")
                    Text(language.text("Normal", "Սովորական")).tag("normal")
                    Text(language.text("Hard", "Ծանր")).tag("high")
                }.pickerStyle(.segmented)
            }
            SessionFocusPicker(model: model, language: language)
            DisclosureGroup {
                // Sore muscles are orange on the body.
                MuscleFigures(values: Dictionary(uniqueKeysWithValues: model.checkIn.sore.map { ($0, 0.5) }), target: 1, language: language, select: toggleSore)
                    .frame(maxWidth: .infinity, maxHeight: 230).padding(.top, 12)
                    .sensoryFeedback(.selection, trigger: model.checkIn.sore)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(language.text("Anything sore?", "Ցավոտ մկաններ կա՞ն")).font(.headline).foregroundStyle(Color.primary)
                    if !model.checkIn.sore.isEmpty {
                        Text(model.checkIn.sore.map { MuscleNames.name($0, language) }.joined(separator: ", ")).font(.subheadline).foregroundStyle(Color.secondaryText)
                    }
                }
            }.accessibilityIdentifier("sore-muscles")
            if model.suggestion?.offersDumbbells == true {
                Toggle(language.text("I have dumbbells today", "Այսօր հանտելներ ունեմ"), isOn: $model.checkIn.dumbbellsToday).font(.headline).accessibilityIdentifier("dumbbells-today")
            }
            creator
        }.card()
    }

    private var creator: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(language.text("Who builds it?", "Ո՞վ կազմի")).font(.headline)
            Picker(language.text("Creator", "Կազմող"), selection: $model.creator) {
                Text(language.text("Algorithm", "Ալգորիթմ")).tag(PlanningViewModel.Creator.algorithm)
                Text(language.text("AI", "ԱԲ")).tag(PlanningViewModel.Creator.ai)
            }.pickerStyle(.segmented).accessibilityIdentifier("creator")
            if model.creator == .ai {
                Button { Task { await model.createWithAI(data: store.data) { store.exercise($0)?.name(.en) ?? $0 } } } label: {
                    if model.isAsking { ProgressView().frame(maxWidth: .infinity, minHeight: 44) }
                    else { WideButtonLabel(title: model.ai == nil ? language.text("Create with AI", "Ստեղծել ԱԲ-ով") : language.text("Create another", "Ստեղծել նորը"), systemImage: "sparkles") }
                }
                .buttonStyle(.borderedProminent).tint(.prominentFill).disabled(model.isAsking).accessibilityIdentifier("create-with-ai")
                NavigationLink { CoachingRulesView(store: store, language: language) } label: {
                    Label(language.text("Rules it follows", "Կանոնները, որոնց հետևում է"), systemImage: "text.book.closed").font(.subheadline.weight(.semibold)).frame(minHeight: 44)
                }.accessibilityIdentifier("edit-coaching-rules")
                if let problem = model.problem {
                    Text(explain(problem)).font(.subheadline).foregroundStyle(Color.caution)
                } else if model.failed {
                    Text(language.text("The AI could not build it. Try again, or use the algorithm.", "ԱԲ-ն չկարողացավ կազմել։ Փորձիր նորից կամ ընտրիր ալգորիթմը։")).font(.subheadline).foregroundStyle(Color.caution)
                } else if let reason = model.ai?.reason {
                    Text(reason).font(.subheadline).foregroundStyle(Color.secondaryText).accessibilityIdentifier("ai-reason")
                } else {
                    Text(language.text("The model on your iPhone chooses from your history, goal and research rules. Nothing is sent away.",
                                       "iPhone-ի մոդելն ընտրում է ըստ պատմությանդ, նպատակիդ և հետազոտությունների կանոնների։ Ոչինչ չի ուղարկվում։"))
                        .font(.caption).foregroundStyle(Color.secondaryText)
                }
            }
            if focusRunsShort {
                Text(language.text("These muscles have only enough exercises for ", "Այս մկանների վարժությունները բավարարում են միայն՝ ") + language.minutes(model.plan?.minutes ?? 0))
                    .font(.subheadline).foregroundStyle(Color.caution)
            }
        }
    }

    private var focusRunsShort: Bool {
        guard !model.focus.isEmpty, !model.isUpdating, let plan = model.plan else { return false }
        return model.checkIn.minutes - plan.minutes > 10
    }

    private func explain(_ failure: AIWorkoutModel.Failure) -> String {
        switch failure {
        case .deviceNotSupported: language.text("This iPhone does not support Apple Intelligence.", "Այս iPhone-ը չի աջակցում Apple Intelligence-ը։")
        case .turnedOff: language.text("Turn on Apple Intelligence in Settings.", "Միացրու Apple Intelligence-ը Կարգավորումներում։")
        case .notReady: language.text("The model is still downloading. Try again later.", "Մոդելը դեռ ներբեռնվում է։ Փորձիր ավելի ուշ։")
        }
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
                PlannedExerciseRow(store: store, item: item, language: language, alternatives: plan.alternatives?[item.id] ?? [],
                                   exchange: { model.exchange(item.id, for: $0) }) { model.removed.insert(item.id) }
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
                Text(language.text("Your priority muscles come first, whatever the week already holds. The rest fills gaps from the past 7 days: primary work earns 1 exposure per workout, assisting work 0.5, and the goal is 2. Time left over gets the muscles trained least.",
                                   "Առաջնահերթ մկանները միշտ առաջինն են՝ անկախ շաբաթվա ծանրաբեռնվածությունից։ Մնացածը լրացնում է վերջին 7 օրվա բացերը․ հիմնական աշխատանքը մեկ մարզման համար տալիս է 1 միավոր, օժանդակը՝ 0.5, նպատակը 2-ն է։ Ավելացած ժամանակը տրվում է ամենաքիչ մարզված մկաններին։"))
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
                if plan.gainsWeightFast == true {
                    Text(language.text("Your weight is rising faster than the 100–200 g a week meant for building muscle.", "Քաշդ աճում է ավելի արագ, քան մկանային զանգվածի համար նախատեսված շաբաթական 100–200 գ-ը։"))
                }
                if plan.unknownEffort {
                    Text(language.text("Some sets have no RIR, so the plan used their date and number.", "Որոշ մոտեցումներ RIR չունեն, ուստի պլանը հաշվի է առել դրանց ամսաթիվն ու քանակը։")).foregroundStyle(Color.secondaryText)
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
    /// Exercises that fit in its place, best match first.
    var alternatives: [String] = []
    var exchange: ((String) -> Void)? = nil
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
            if let exchange, !alternatives.isEmpty {
                Menu {
                    ForEach(alternatives.compactMap(store.exercise)) { other in Button(other.name(language)) { exchange(other.id) } }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath").font(.footnote.bold()).foregroundStyle(Color.secondaryText)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        .accessibilityLabel(language.text("Swap ", "Փոխարինել՝ ") + name)
                }.accessibilityIdentifier("swap-exercise")
            }
            if let remove {
                Button(language.text("Remove ", "Հեռացնել՝ ") + name, systemImage: "xmark", action: remove)
                    .labelStyle(.iconOnly).font(.footnote.bold()).foregroundStyle(Color.secondaryText)
                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()).buttonStyle(.plain)
            }
        }
    }
}
