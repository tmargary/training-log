import SwiftUI
import TrainingCore

extension View {
    /// Presents a message and clears it when dismissed.
    func errorAlert(_ title: String, message: Binding<String?>) -> some View {
        alert(title, isPresented: Binding(get: { message.wrappedValue != nil }, set: { if !$0 { message.wrappedValue = nil } })) {
            Button("OK", role: .cancel) { message.wrappedValue = nil }
        } message: { Text(message.wrappedValue ?? "") }
    }
}

/// Searchable exercise list in a sheet with a cancel button.
struct ExercisePickerSheet: View {
    let catalog: [ExerciseDefinition]
    let language: TrainingLanguage
    let choose: (ExerciseDefinition) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            CatalogView(catalog: catalog, language: language, choose: choose)
                .toolbar { ToolbarItem(placement: .cancellationAction) {
                    Button(language.text("Cancel", "Չեղարկել")) { dismiss() }
                } }
        }
    }
}

/// Entry form for one set. `save` returns an error message, or nil after saving, which closes the sheet.
struct SetFormSheet: View {
    let title: String
    let unit: ExerciseUnit
    let index: Int
    var initial: WorkoutSet? = nil
    let language: TrainingLanguage
    let save: (Double?, Double, Int?) -> String?
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                SetEditor(language: language, unit: unit, index: index, initial: initial) { weight, amount, rir in
                    error = save(weight, amount, rir)
                    if error == nil { dismiss() }
                    return error == nil
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Չեղարկել")) { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}

/// Reorder and remove menu items shared by the live workout and the history editor.
struct ExerciseOrderMenuItems: View {
    let exerciseID: UUID
    let exercises: [WorkoutExercise]
    let language: TrainingLanguage
    let move: (Int) -> Void
    let remove: () -> Void

    var body: some View {
        Button(language.text("Move up", "Տեղափոխել վերև")) { move(-1) }.disabled(exercises.first?.id == exerciseID)
        Button(language.text("Move down", "Տեղափոխել ներքև")) { move(1) }.disabled(exercises.last?.id == exerciseID)
        Button(language.text("Remove exercise", "Հեռացնել վարժությունը"), role: .destructive, action: remove)
    }
}
