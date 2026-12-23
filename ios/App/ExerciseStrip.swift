import SwiftUI
import TrainingCore

/// The workout's exercises as pictures with their progress. Tapping one opens it.
struct ExerciseStrip: View {
    let exercises: [WorkoutExercise]
    let profiles: [String: ExerciseProfile]
    let selected: UUID?
    let language: TrainingLanguage
    let select: (UUID) -> Void
    let add: () -> Void

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(exercises) { exercise in
                        Button { select(exercise.id) } label: { item(exercise) }
                            .buttonStyle(.plain).id(exercise.id)
                            .accessibilityLabel(exercise.definition.name(language))
                            .accessibilityValue("\(logged(exercise))/\(exercise.sets.count) " + language.text("sets", "մոտեցում"))
                            .accessibilityAddTraits(exercise.id == selected ? .isSelected : [])
                            .accessibilityIdentifier("workout-exercise")
                    }
                    Button(action: add) {
                        Image(systemName: "plus").font(.title3.weight(.semibold)).foregroundStyle(Color.brand)
                            .frame(width: Self.side, height: Self.side)
                            .background(Color.imageBackground, in: RoundedRectangle(cornerRadius: Self.side / 4, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(language.text("Add exercise", "Ավելացնել վարժություն")).accessibilityIdentifier("add-exercise")
                }
                .padding(.horizontal, 20).padding(.vertical, 6)
            }
            .scrollIndicators(.hidden)
            .onChange(of: selected, initial: true) { _, id in withAnimation(Motion.enter) { scroll.scrollTo(id, anchor: .center) } }
        }
    }

    private static let side: CGFloat = 48

    private func logged(_ exercise: WorkoutExercise) -> Int { exercise.sets.filter(\.isLogged).count }

    private func item(_ exercise: WorkoutExercise) -> some View {
        let isSelected = exercise.id == selected
        return VStack(spacing: 4) {
            ExerciseThumbnail(name: profiles[exercise.definition.id]?.frames.first, side: Self.side)
                .overlay { RoundedRectangle(cornerRadius: Self.side / 4, style: .continuous).strokeBorder(Color.brand, lineWidth: isSelected ? 3 : 0) }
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
