import SwiftUI
import TrainingCore

/// Shows body weight and sleep for a workout and opens a form to change them.
/// `save` returns an error message, or nil after saving.
struct WorkoutVitalsRow: View {
    let workout: WorkoutSession
    let language: TrainingLanguage
    let save: (Double?, Double?) -> String?
    @State private var editing = false

    var body: some View {
        Button { editing = true } label: {
            LabeledContent(language.text("Body weight · sleep", "Մարմնի քաշ · քուն")) { Text(workout.vitalsSummary(language)) }
        }
        .foregroundStyle(Color.primary)
        .accessibilityIdentifier("workout-vitals")
        .sheet(isPresented: $editing) { WorkoutVitalsForm(workout: workout, language: language, save: save) }
    }

}

extension WorkoutSession {
    /// Body weight and sleep, with a dash when only one is known.
    func vitalsSummary(_ language: TrainingLanguage) -> String {
        if bodyWeightKg == nil && sleepHours == nil { return language.text("Add", "Ավելացնել") }
        let weight = bodyWeightKg.map { language.kilograms($0) }
        let sleep = sleepHours.map { "\(language.number($0)) \(language.text("h", "ժ"))" }
        return "\(weight ?? "—") · \(sleep ?? "—")"
    }
}

struct WorkoutVitalsForm: View {
    let language: TrainingLanguage
    let save: (Double?, Double?) -> String?
    @State private var weight: String
    @State private var sleep: String
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    init(workout: WorkoutSession, language: TrainingLanguage, save: @escaping (Double?, Double?) -> String?) {
        self.language = language
        self.save = save
        _weight = State(initialValue: workout.bodyWeightKg?.formatted(.number.grouping(.never)) ?? "")
        _sleep = State(initialValue: workout.sleepHours?.formatted(.number.grouping(.never)) ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                field(language.text("Body weight · kg", "Մարմնի քաշ · կգ"), text: $weight, identifier: "vitals-weight")
                field(language.text("Sleep · hours", "Քուն · ժամ"), text: $sleep, identifier: "vitals-sleep")
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle(language.text("Body weight and sleep", "Մարմնի քաշ և քուն"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Չեղարկել")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.text("Save", "Պահպանել"), action: submit).disabled(!isValid).accessibilityIdentifier("vitals-save")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// An empty field clears the value. Text that is not a number must not silently erase it.
    private var isValid: Bool { [weight, sleep].allSatisfy { $0.isEmpty || Double(userInput: $0) != nil } }

    private func submit() {
        error = save(Double(userInput: weight), Double(userInput: sleep))
        if error == nil { dismiss() }
    }

    private func field(_ title: String, text: Binding<String>, identifier: String) -> some View {
        VStack(alignment: .leading) {
            Text(title).font(.caption).foregroundStyle(Color.secondaryText).accessibilityHidden(true)
            TextField("—", text: text).keyboardType(.decimalPad).closesKeyboardOnTapOutside().accessibilityLabel(title).accessibilityIdentifier(identifier)
        }
    }
}
