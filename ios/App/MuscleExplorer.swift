import SwiftUI
import TrainingCore

/// What one exercise did for a muscle in one workout.
struct MuscleWork: Identifiable {
    let id: UUID
    let day: String
    let exercise: ExerciseDefinition
    let isPrimary: Bool
    let sets: Int
}

extension WorkoutStore {
    /// Exercises with working sets that trained the muscle, main ones first within a workout.
    func work(on muscle: String, in workouts: [WorkoutSession]) -> [MuscleWork] {
        workouts.sorted { $0.startedAt > $1.startedAt }.flatMap { workout in
            workout.exercises.compactMap { exercise -> MuscleWork? in
                guard exercise.workingSets > 0, let share = profile(for: exercise.definition.id)?.roles[muscle], share > 0 else { return nil }
                return MuscleWork(id: exercise.id, day: MetricService.day(workout.startedAt), exercise: exercise.definition, isPrimary: share >= 1, sets: exercise.workingSets)
            }.sorted { $0.isPrimary && !$1.isPrimary }
        }
    }
}

/// A page opened from inside a list row. The screen that shows the list presents it, because rows cannot.
enum TrainingDestination: Hashable {
    case exercise(ExerciseDefinition), muscle(String), unclassified
}

private struct OpensTraining: ViewModifier {
    @Binding var destination: TrainingDestination?
    let store: WorkoutStore
    let language: TrainingLanguage

    func body(content: Content) -> some View {
        content.navigationDestination(item: $destination) { destination in
            switch destination {
            case .exercise(let exercise): ExerciseDetailView(store: store, exercise: exercise, language: language)
            case .muscle(let muscle): MuscleExercisesView(store: store, muscle: muscle, language: language)
            case .unclassified: UnclassifiedExercisesView(store: store, language: language)
            }
        }
    }
}

extension View {
    func opensTraining(_ destination: Binding<TrainingDestination?>, store: WorkoutStore, language: TrainingLanguage) -> some View {
        modifier(OpensTraining(destination: destination, store: store, language: language))
    }
}

/// A body map whose muscles can be tapped, on the figure or by name, to see the exercises behind them.
struct MuscleExplorer<Idle: View>: View {
    enum Style {
        /// Main and assisting muscles of some exercises.
        case roles
        /// Progress towards the weekly goal of two.
        case coverage(TrainingDashboard)
    }

    let store: WorkoutStore
    let values: [String: Double]
    let workouts: [WorkoutSession]
    let style: Style
    let language: TrainingLanguage
    @Binding var destination: TrainingDestination?
    var height: CGFloat = 270
    /// Shown while no muscle is chosen.
    @ViewBuilder let idle: Idle
    @State private var selected: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MuscleFigures(values: values, target: 2, language: language, selected: selected, select: toggle)
                .frame(maxWidth: .infinity, maxHeight: height)
            switch style {
            case .roles: names
            case .coverage: CoverageLegend(language: language).frame(maxWidth: .infinity)
            }
            if let selected { detail(selected).transition(.opacity) } else { idle.transition(.opacity) }
        }
        .motion(Motion.enter, value: selected)
        .sensoryFeedback(.selection, trigger: selected)
    }

    private func toggle(_ muscle: String) { selected = selected == muscle ? nil : muscle }

    private var names: some View {
        FlowLayout(spacing: 6) {
            ForEach(MuscleNames.order.filter { values[$0, default: 0] > 0 }.sorted { values[$0, default: 0] > values[$1, default: 0] }, id: \.self) { muscle in
                let isPrimary = values[muscle, default: 0] >= 2
                MuscleChip(name: MuscleNames.name(muscle, language), role: MuscleRole.name(isPrimary, language), colour: isPrimary ? .mint : .orange,
                           isSelected: selected == muscle) { toggle(muscle) }
                    .accessibilityIdentifier("muscle-" + muscle)
            }
        }
    }

    @ViewBuilder
    private func detail(_ muscle: String) -> some View {
        let work = store.work(on: muscle, in: workouts)
        VStack(alignment: .leading, spacing: 12) {
            Divider()
            HStack(alignment: .firstTextBaseline) {
                Text(MuscleNames.name(muscle, language)).font(.headline).accessibilityIdentifier("muscle-detail")
                Spacer()
                Text(total(muscle, work)).font(.subheadline).monospacedDigit().foregroundStyle(Color.secondaryText)
            }
            if case .coverage(let dashboard) = style { MuscleWeek(dashboard: dashboard, muscle: muscle, language: language) }
            MuscleWorkList(store: store, muscle: muscle, work: work, isWeek: isWeek, language: language, destination: $destination)
        }
    }

    private var isWeek: Bool { if case .coverage = style { true } else { false } }

    private func total(_ muscle: String, _ work: [MuscleWork]) -> String {
        isWeek ? "\(language.number(values[muscle, default: 0])) / 2" : language.sets(work.reduce(0) { $0 + $1.sets })
    }
}

/// The exercises that trained a muscle. For a week they show their day, and a link to more exercises follows.
struct MuscleWorkList: View {
    let store: WorkoutStore
    let muscle: String
    let work: [MuscleWork]
    let isWeek: Bool
    let language: TrainingLanguage
    @Binding var destination: TrainingDestination?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if work.isEmpty { Text(language.text("Not trained in this period.", "Այս ընթացքում չի մարզվել։")).font(.subheadline).foregroundStyle(Color.secondaryText) }
            ForEach(work) { row($0) }
            if isWeek {
                Button { destination = .muscle(muscle) } label: {
                    HStack {
                        Text(language.text("Exercises for this muscle", "Վարժություններ այս մկանի համար"))
                        Spacer()
                        DisclosureChevron()
                    }.font(.subheadline.weight(.semibold)).frame(minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(.borderless).accessibilityIdentifier("muscle-exercises")
            }
        }
    }

    private func row(_ work: MuscleWork) -> some View {
        let role = MuscleRole.name(work.isPrimary, language) + " · " + language.sets(work.sets)
        return ExerciseButton(store: store, exercise: work.exercise, language: language, destination: $destination) {
            Text(isWeek ? language.day(work.day) + " · " + role : role).font(.caption).foregroundStyle(Color.secondaryText)
        }.accessibilityIdentifier("muscle-work")
    }
}

extension MuscleExplorer where Idle == MuscleHint {
    init(store: WorkoutStore, values: [String: Double], workouts: [WorkoutSession], style: Style, language: TrainingLanguage, destination: Binding<TrainingDestination?>) {
        self.init(store: store, values: values, workouts: workouts, style: style, language: language, destination: destination) { MuscleHint(language: language) }
    }
}

struct MuscleHint: View {
    let language: TrainingLanguage
    var body: some View {
        Text(language.text("Tap a muscle to see its exercises.", "Հպիր մկանին՝ վարժությունները տեսնելու համար։")).font(.caption).foregroundStyle(Color.secondaryText)
    }
}

enum MuscleRole {
    static func name(_ isPrimary: Bool, _ language: TrainingLanguage) -> String {
        isPrimary ? language.text("Primary", "Հիմնական") : language.text("Assisting", "Օժանդակ")
    }
}

/// Catalog exercises that train one muscle, main ones first.
struct MuscleExercisesView: View {
    let store: WorkoutStore
    let muscle: String
    let language: TrainingLanguage

    var body: some View {
        List(store.exercises(matching: ExerciseFilter(muscle: muscle), includingLibrary: false, language)) { exercise in
            NavigationLink { ExerciseDetailView(store: store, exercise: exercise, language: language) } label: {
                ExerciseRow(exercise: exercise, profile: store.profiles[exercise.id], language: language)
            }
        }
        .navigationTitle(MuscleNames.name(muscle, language))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The user's exercises that count for no muscle yet, most trained first. Tapping one opens its editor.
struct UnclassifiedExercisesView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var editing: ExerciseDefinition?

    var body: some View {
        let exercises = store.unclassifiedExercises
        List {
            Section {
                ForEach(exercises, id: \.exercise.id) { item in
                    Button { editing = item.exercise } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.exercise.name(language)).font(.headline)
                                Text(language.workouts(item.workouts)).font(.caption).foregroundStyle(Color.secondaryText)
                            }
                            Spacer()
                            DisclosureChevron()
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("unclassified-exercise")
                }
            } footer: {
                if !exercises.isEmpty {
                    Text(language.text("Choose the muscles these train, so they count on the body map and in your weekly goals.",
                                       "Ընտրիր, թե որ մկաններն են դրանք մարզում, որ հաշվվեն մարմնի քարտեզում և շաբաթական նպատակներում։"))
                }
            }
        }
        .overlay {
            if exercises.isEmpty {
                ContentUnavailableView(language.text("Every exercise has muscles", "Բոլոր վարժություններն ունեն մկաններ"), systemImage: "checkmark.circle")
            }
        }
        .motion(Motion.enter, value: exercises.count)
        .navigationTitle(language.text("Exercises without muscles", "Վարժություններ առանց մկանների")).navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { ExerciseEditor(store: store, exercise: $0, language: language) }
    }
}

/// A muscle's name with its colour on the body map.
struct MuscleChip: View {
    let name: String
    let role: String
    let colour: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle().fill(colour).frame(width: 8, height: 8)
                Text(name).font(.subheadline.weight(.medium)).foregroundStyle(isSelected ? Color.white : .primary)
            }
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(isSelected ? Color.prominentFill : Color.imageBackground, in: Capsule())
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name).accessibilityValue(role).accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Marks the muscles of an exercise on the body: a tap makes a muscle primary, the next one assisting, the third clears it.
struct MuscleRolePicker: View {
    /// 1 for primary muscles, 0.5 for assisting ones.
    @Binding var muscles: [String: Double]
    let language: TrainingLanguage

    /// Whole parts of the body, chosen with one tap.
    private static let groups: [(id: String, en: String, hy: String, muscles: [String])] = [
        ("chest", "Chest", "Կուրծք", ["chest"]),
        ("back", "Back", "Մեջք", ["upperBack", "lats"]),
        ("shoulders", "Shoulders", "Ուսեր", ["shoulders"]),
        ("arms", "Arms", "Ձեռքեր", ["biceps", "triceps"]),
        ("legs", "Legs", "Ոտքեր", ["quads", "hamstrings", "glutes"]),
        ("core", "Core", "Կորիզ", ["core"])
    ]

    var body: some View {
        VStack(spacing: 10) {
            FlowLayout(spacing: 6) {
                ForEach(Self.groups, id: \.id) { group in
                    let isChosen = group.muscles.allSatisfy { muscles[$0] == 1 }
                    ChoiceChip(title: language.text(group.en, group.hy), isSelected: isChosen) {
                        for muscle in group.muscles { muscles[muscle] = isChosen ? nil : 1 }
                    }.accessibilityIdentifier("group-" + group.id)
                }
            }
            MuscleFigures(values: muscles, target: 1, language: language, select: advance).frame(maxWidth: .infinity, maxHeight: 230)
            FlowLayout(spacing: 6) {
                ForEach(MuscleNames.order.filter { muscles[$0] != nil }, id: \.self) { muscle in
                    let isPrimary = muscles[muscle] == 1
                    MuscleChip(name: MuscleNames.name(muscle, language), role: MuscleRole.name(isPrimary, language), colour: isPrimary ? .mint : .orange,
                               isSelected: false) { advance(muscle) }
                        .accessibilityIdentifier("muscle-" + muscle)
                }
            }
            Menu {
                ForEach(MuscleNames.order, id: \.self) { muscle in
                    Picker(MuscleNames.name(muscle, language), selection: role(of: muscle)) {
                        Text(language.text("Not trained", "Չի մարզվում")).tag(0.0)
                        Text(MuscleRole.name(true, language)).tag(1.0)
                        Text(MuscleRole.name(false, language)).tag(0.5)
                    }.pickerStyle(.menu)
                }
            } label: { Label(language.text("Choose by name", "Ընտրել անունով"), systemImage: "list.bullet").font(.subheadline.weight(.semibold)).frame(minHeight: 44) }
                .accessibilityIdentifier("muscles-by-name")
        }
        .padding(.vertical, 4)
        .motion(Motion.enter, value: muscles)
        .sensoryFeedback(.selection, trigger: muscles)
    }

    private func advance(_ muscle: String) { muscles[muscle] = switch muscles[muscle] { case nil: 1; case 1: 0.5; default: nil } }

    private func role(of muscle: String) -> Binding<Double> {
        Binding(get: { muscles[muscle] ?? 0 }, set: { muscles[muscle] = $0 == 0 ? nil : $0 })
    }
}

/// Places items in lines and starts a new line when the next one does not fit.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let frames = frames(width: proposal.width ?? .infinity, subviews)
        return CGSize(width: proposal.width ?? frames.map(\.maxX).max() ?? 0, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, frames(width: bounds.width, subviews)) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: ProposedViewSize(frame.size))
        }
    }

    private func frames(width: CGFloat, _ subviews: Subviews) -> [CGRect] {
        var origin = CGPoint.zero, lineHeight: CGFloat = 0
        return subviews.map { subview in
            let ideal = subview.sizeThatFits(.unspecified)
            let size = ideal.width > width ? subview.sizeThatFits(ProposedViewSize(width: width, height: nil)) : ideal
            if origin.x > 0, origin.x + size.width > width { origin = CGPoint(x: 0, y: origin.y + lineHeight); lineHeight = 0 }
            defer { origin.x += size.width + spacing; lineHeight = max(lineHeight, size.height) }
            return CGRect(origin: origin, size: size)
        }
    }
}
