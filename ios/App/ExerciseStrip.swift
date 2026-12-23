import SwiftUI
import TrainingCore

/// The workout's exercises as pictures with their progress. Tapping one opens it, holding and dragging moves it.
struct ExerciseStrip: View {
    let exercises: [WorkoutExercise]
    let profiles: [String: ExerciseProfile]
    let selected: UUID?
    let language: TrainingLanguage
    let select: (UUID) -> Void
    let add: () -> Void
    let arrange: () -> Void
    /// Moves the first exercise to the place of the second.
    let move: (UUID, UUID) -> Void
    @State private var target: UUID?

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(exercises) { exercise in
                        Button { select(exercise.id) } label: { item(exercise) }
                            .buttonStyle(.plain).id(exercise.id)
                            .draggable(exercise.id.uuidString) {
                                ExerciseThumbnail(name: profiles[exercise.definition.id]?.frames.first, side: Self.side)
                            }
                            .dropDestination(for: String.self) { dropped, _ in
                                guard let id = dropped.first.flatMap(UUID.init(uuidString:)), id != exercise.id, exercises.contains(where: { $0.id == id }) else { return false }
                                move(id, exercise.id)
                                return true
                            } isTargeted: { isOver in target = isOver ? exercise.id : target == exercise.id ? nil : target }
                            .accessibilityLabel(exercise.definition.name(language))
                            .accessibilityValue("\(logged(exercise))/\(exercise.sets.count) " + language.text("sets", "մոտեցում"))
                            .accessibilityAddTraits(exercise.id == selected ? .isSelected : [])
                            .accessibilityIdentifier("workout-exercise")
                    }
                    tile("plus", language.text("Add exercise", "Ավելացնել վարժություն"), action: add).accessibilityIdentifier("add-exercise")
                    if exercises.count > 1 {
                        tile("arrow.up.arrow.down", language.text("Reorder exercises", "Դասավորել վարժությունները"), action: arrange).accessibilityIdentifier("arrange-strip")
                    }
                }
                .padding(.horizontal, 20).padding(.vertical, 6)
            }
            .scrollIndicators(.hidden)
            .motion(Motion.enter, value: exercises.map(\.id))
            .sensoryFeedback(.impact, trigger: exercises.map(\.id))
            .onChange(of: selected, initial: true) { _, id in withAnimation(Motion.enter) { scroll.scrollTo(id, anchor: .center) } }
        }
    }

    private static let side: CGFloat = 48

    private func tile(_ symbol: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.title3.weight(.semibold)).foregroundStyle(Color.brand)
                .frame(width: Self.side, height: Self.side)
                .background(Color.imageBackground, in: RoundedRectangle(cornerRadius: Self.side / 4, style: .continuous))
        }
        .buttonStyle(.plain).accessibilityLabel(title)
    }

    private func logged(_ exercise: WorkoutExercise) -> Int { exercise.sets.filter(\.isLogged).count }

    private func item(_ exercise: WorkoutExercise) -> some View {
        let isSelected = exercise.id == selected
        return VStack(spacing: 4) {
            ExerciseThumbnail(name: profiles[exercise.definition.id]?.frames.first, side: Self.side)
                .overlay { RoundedRectangle(cornerRadius: Self.side / 4, style: .continuous).strokeBorder(Color.brand, lineWidth: isSelected ? 3 : 0) }
                .scaleEffect(exercise.id == target ? 1.15 : 1).motion(Motion.enter, value: target)
            if exercise.isComplete {
                Image(systemName: "checkmark.circle.fill").font(.footnote).imageScale(.large).foregroundStyle(Color.success)
            } else {
                Text("\(logged(exercise))/\(exercise.sets.count)").monospacedDigit().foregroundStyle(isSelected ? Color.brand : .secondaryText)
            }
        }
        .font(.caption.weight(isSelected ? .bold : .regular))
        .contentShape(Rectangle())
    }
}

extension WorkoutExercise {
    var isComplete: Bool { !sets.isEmpty && sets.allSatisfy(\.isLogged) }
}
