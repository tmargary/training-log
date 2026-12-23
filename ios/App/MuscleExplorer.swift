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

/// A screen opened from a body map. The screen that shows the map presents it, because rows of a list cannot.
enum TrainingDestination: Hashable {
    case exercise(ExerciseDefinition), muscle(String)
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
        case coverage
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

    private func detail(_ muscle: String) -> some View {
        let work = store.work(on: muscle, in: workouts)
        return VStack(alignment: .leading, spacing: 12) {
            Divider()
            HStack(alignment: .firstTextBaseline) {
                Text(MuscleNames.name(muscle, language)).font(.headline).accessibilityIdentifier("muscle-detail")
                Spacer()
                Text(style == .coverage ? "\(language.number(values[muscle, default: 0])) / 2" : language.sets(work.reduce(0) { $0 + $1.sets }))
                    .font(.subheadline).monospacedDigit().foregroundStyle(Color.secondaryText)
            }
            if work.isEmpty { Text(language.text("Not trained in this period.", "Այս ընթացքում չի մարզվել։")).font(.subheadline).foregroundStyle(Color.secondaryText) }
            ForEach(work) { row($0) }
            if style == .coverage {
                Button { destination = .muscle(muscle) } label: {
                    HStack {
                        Text(language.text("Exercises for this muscle", "Վարժություններ այս մկանի համար"))
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote.bold()).accessibilityHidden(true)
                    }.font(.subheadline.weight(.semibold)).frame(minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(.borderless).accessibilityIdentifier("muscle-exercises")
            }
        }
    }

    private func row(_ work: MuscleWork) -> some View {
        let role = MuscleRole.name(work.isPrimary, language) + " · " + language.sets(work.sets)
        return Button { destination = .exercise(store.exercise(work.exercise.id) ?? work.exercise) } label: {
            HStack(spacing: 12) {
                ExerciseThumbnail(name: store.profile(for: work.exercise.id)?.frames.first, side: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(work.exercise.name(language)).font(.subheadline.weight(.semibold)).foregroundStyle(Color.primary)
                    Text(style == .coverage ? language.day(work.day) + " · " + role : role).font(.caption).foregroundStyle(Color.secondaryText)
                }.multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Color.secondaryText).accessibilityHidden(true)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityIdentifier("muscle-work")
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
        List(ExerciseFilter(muscle: muscle).apply(to: store.catalog, profiles: store.profiles, language: language)) { exercise in
            NavigationLink { ExerciseDetailView(store: store, exercise: exercise, language: language) } label: {
                ExerciseRow(exercise: exercise, profile: store.profiles[exercise.id], language: language)
            }
        }
        .navigationTitle(MuscleNames.name(muscle, language))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A muscle's name with its colour on the body map.
private struct MuscleChip: View {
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
