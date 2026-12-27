import SwiftUI
import TrainingCore

/// The time and the muscles that a workout is planned for.
struct WorkoutChoices: View {
    @Binding var minutes: Int
    @Binding var focus: WorkoutFocus
    let language: TrainingLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(language.text("How long?", "Որքա՞ն")).font(.headline)
                MinutesPicker(minutes: $minutes, isStretching: focus.isStretching, language: language)
            }
            SessionFocusPicker(focus: $focus, language: language)
        }.padding(.vertical, 6).growsDownward()
    }
}

/// The exercises of a planned day or a routine: their order, their sets, and adding or removing one.
struct PlannedExercisesSection: View {
    let store: WorkoutStore
    @Binding var exercises: [PlannedDay.Exercise]
    @Binding var destination: TrainingDestination?
    @Binding var isPicking: Bool
    let isBusy: Bool
    let footer: String
    let language: TrainingLanguage
    /// Asks the algorithm again. Nil when another creator is chosen.
    let suggest: (() -> Void)?

    var body: some View {
        Section {
            ForEach(exercises) { item in
                VStack(alignment: .leading, spacing: 4) {
                    if let exercise = store.exercise(item.id) {
                        ExerciseButton(store: store, exercise: exercise, language: language, destination: $destination) { EmptyView() }
                    } else { Text(item.id) }
                    Stepper(value: sets(of: item), in: 1...PlannedDay.Exercise.mostSets) {
                        Text(language.target(sets: item.sets, low: item.low, high: item.high, unit: store.exercise(item.id)?.unit, bothSides: store.profile(for: item.id)?.bothSides == true)).font(.subheadline).foregroundStyle(Color.secondaryText).monospacedDigit()
                    }
                }
                .opacity(isBusy ? 0.5 : 1).accessibilityIdentifier("planned-exercise")
            }
            .onMove { exercises.move(fromOffsets: $0, toOffset: $1) }
            .onDelete { exercises.remove(atOffsets: $0) }
            Button(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus") { isPicking = true }.accessibilityIdentifier("add-planned-exercise")
            if let suggest {
                Button(language.text("Suggest exercises again", "Կրկին առաջարկել վարժություններ"), systemImage: "arrow.clockwise", action: suggest).disabled(isBusy)
            }
        } header: {
            HStack {
                Text(language.text("Exercises", "Վարժություններ"))
                Spacer()
                PlanFacts(plan: PlannedDay(day: "", minutes: 0, exercises: exercises).plan, language: language)
            }
        } footer: { Text(footer) }
    }

    private func sets(of item: PlannedDay.Exercise) -> Binding<Int> {
        Binding(get: { item.sets }, set: { sets in
            if let index = exercises.firstIndex(where: { $0.id == item.id }) { exercises[index].sets = sets }
        })
    }
}

extension [PlannedDay.Exercise] {
    /// Adds a chosen exercise once.
    mutating func add(_ exercise: ExerciseDefinition) {
        if !contains(where: { $0.id == exercise.id }) { append(PlannedDay.Exercise(added: exercise)) }
    }
}
