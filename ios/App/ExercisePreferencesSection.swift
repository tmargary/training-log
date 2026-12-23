import SwiftUI
import TrainingCore

/// Planning preferences for one exercise: weight step and how often to suggest it.
@MainActor
struct ExercisePreferencesSection: View {
    @ObservedObject var store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage

    var body: some View {
        let preferences = store.data.exercisePreferences(for: exercise.id)
        Section(language.text("Suggestions", "Առաջարկներ")) {
            Toggle(language.text("Suggest less often", "Առաջարկել ավելի հազվադեպ"), isOn: Binding(
                get: { preferences.suggestLess }, set: { value in update { $0.suggestLess = value } }
            )).accessibilityIdentifier("suggest-less")
            if exercise.unit.needsWeight {
                Stepper(value: Binding(get: { step }, set: { value in update { $0.increment = value } }),
                        in: ExercisePreferences.incrementRange, step: 0.25) {
                    LabeledContent(language.text("Weight step", "Քաշի քայլ"), value: "\(step.formatted()) \(language.text("kg", "կգ"))")
                }
            }
        }
    }

    private var step: Double { store.weightStep(for: exercise.id) }

    private func update(_ change: (inout ExercisePreferences) -> Void) {
        store.updateData { data in
            var preferences = data.exercisePreferences(for: exercise.id)
            change(&preferences)
            try data.setExercisePreferences(preferences, for: exercise.id)
        }
    }
}
