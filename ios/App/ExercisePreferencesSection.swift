import SwiftUI
import TrainingCore

/// Preferences for one exercise: how often to suggest it, its weight step and its bar.
@MainActor
struct ExercisePreferencesSection: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage

    var body: some View {
        let preferences = store.data.exercisePreferences(for: exercise.id)
        Section(language.text("Suggestions", "Առաջարկներ")) {
            Toggle(isOn: Binding(get: { preferences.suggestLess }, set: { value in update { $0.suggestLess = value } })) {
                Text(language.text("Suggest less often", "Առաջարկել ավելի հազվադեպ"))
                Text(language.text("Suggested workouts prefer similar exercises. Your routines stay the same.",
                                   "Առաջարկվող մարզումները նախընտրում են նմանատիպ վարժություններ։ Քո ծրագրերը չեն փոխվում։"))
            }.accessibilityIdentifier("suggest-less")
            if exercise.unit.needsWeight {
                weightStepper(language.text("Weight step", "Քաշի քայլ"), value: store.weightStep(for: exercise.id),
                              range: ExercisePreferences.incrementRange, step: 0.25) { $0.increment = $1 }
            }
            if let bar = store.barWeight(for: exercise.id) {
                weightStepper(language.text("Bar weight", "Ձողի քաշ"), value: bar,
                              range: ExercisePreferences.barRange, step: 0.5) { $0.bar = $1 }
            }
        }
    }

    private func weightStepper(_ title: String, value: Double, range: ClosedRange<Double>, step: Double,
                               save: @escaping (inout ExercisePreferences, Double) -> Void) -> some View {
        Stepper(value: Binding(get: { value }, set: { new in update { save(&$0, new) } }), in: range, step: step) {
            LabeledContent(title, value: language.kilograms(value))
        }
    }

    private func update(_ change: (inout ExercisePreferences) -> Void) {
        store.updateData { data in
            var preferences = data.exercisePreferences(for: exercise.id)
            change(&preferences)
            try data.setExercisePreferences(preferences, for: exercise.id)
        }
    }
}
