import SwiftUI
import TrainingCore

/// Chooses how often plans pick an exercise. In a menu it opens as a list of its own.
@MainActor
struct SuggestionPicker: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage
    var explains = false

    /// The planner knows an exercise by its name in the catalog, which an imported workout can spell differently.
    private var known: ExerciseDefinition { store.catalog.first { $0.id == exercise.id } ?? exercise }

    var body: some View {
        let frequency = store.data.suggestionFrequency(of: known)
        Picker(selection: Binding(get: { frequency }, set: { new in store.updateData { try $0.setSuggestionFrequency(new, of: known) } })) {
            // Exercises are left out by the training preferences, which have to exist for that.
            ForEach(SuggestionFrequency.allCases.filter { $0 != .never || store.data.hasTrainingPreferences }, id: \.self) { Text($0.title(language)).tag($0) }
        } label: {
            Text(language.text("Suggest", "Առաջարկել"))
            if explains, let explanation = frequency.explanation(language) { Text(explanation) }
        }
        .pickerStyle(.menu).accessibilityIdentifier("suggestion-frequency")
    }
}

private extension SuggestionFrequency {
    func title(_ language: TrainingLanguage) -> String {
        switch self {
        case .normal: language.text("Normally", "Սովորաբար")
        case .less: language.text("Less often", "Ավելի հազվադեպ")
        case .never: language.text("Never", "Երբեք")
        }
    }

    func explanation(_ language: TrainingLanguage) -> String? {
        switch self {
        case .normal: nil
        case .less: language.text("Suggested workouts prefer similar exercises. Your routines stay the same.",
                                  "Առաջարկվող մարզումները նախընտրում են նմանատիպ վարժություններ։ Քո ծրագրերը չեն փոխվում։")
        case .never: language.text("Left out of suggested workouts and routines. You can still add it yourself.",
                                   "Չի ներառվում առաջարկվող մարզումներում և ծրագրերում։ Դու միշտ կարող ես ինքդ ավելացնել այն։")
        }
    }
}

/// Preferences for one exercise: how often to suggest it, its weight step and its bar.
@MainActor
struct ExercisePreferencesSection: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage

    var body: some View {
        Section(language.text("Suggestions", "Առաջարկներ")) {
            SuggestionPicker(store: store, exercise: exercise, language: language, explains: true)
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
            LabeledContent(title) { Text(language.kilograms(value)).rollingNumber(value) }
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
