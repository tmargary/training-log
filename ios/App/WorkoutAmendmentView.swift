import SwiftUI
import TrainingCore

/// Edits a finished workout as a draft: nothing is stored until the user saves.
@MainActor
struct WorkoutAmendmentView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var amendment: WorkoutAmendment
    @State private var setForm: SetForm?
    @State private var picking = false
    @State private var changing: WorkoutExercise?
    @State private var changed: UUID?
    @State private var discarding = false
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    private struct SetForm: Identifiable {
        enum Mode { case add(isDrop: Bool), edit(WorkoutSet) }
        let id = UUID()
        let exercise: WorkoutExercise
        let index: Int
        let mode: Mode
        var initial: WorkoutSet? { if case .edit(let set) = mode { return set }; return nil }
    }

    init(store: WorkoutStore, amendment: WorkoutAmendment, language: TrainingLanguage) {
        self.store = store
        self.language = language
        _amendment = State(initialValue: amendment)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    DatePicker(language.text("Started", "Սկիզբ"), selection: startDate, in: ...Date())
                        .accessibilityIdentifier("amend-date")
                    WorkoutVitalsRow(workout: amendment.draft, language: language) { weight, sleep in
                        errorMessage { try amendment.updateVitals(bodyWeightKg: weight, sleepHours: sleep) }
                    }
                }
                ForEach(amendment.draft.exercises) { exercise in exerciseSection(exercise) }
                Button(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus.circle") { picking = true }
                    .accessibilityIdentifier("amend-add-exercise")
            }
            .navigationTitle(language.text("Edit workout", "Խմբագրել մարզումը"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(language.text("Cancel", "Չեղարկել")) { if amendment.hasChanges { discarding = true } else { dismiss() } }
                        .accessibilityIdentifier("amend-cancel")
                        .confirmationDialog(language.text("Discard your changes?", "Չեղարկե՞լ փոփոխությունները"), isPresented: $discarding, titleVisibility: .visible) {
                            Button(language.text("Discard changes", "Չեղարկել փոփոխությունները"), role: .destructive) { dismiss() }
                        }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.text("Save", "Պահպանել"), action: save)
                        .disabled(!amendment.hasChanges).accessibilityIdentifier("amend-save")
                }
            }
        }
        .interactiveDismissDisabled(amendment.hasChanges)
        .errorAlert(language.text("Could not save", "Չհաջողվեց պահպանել"), message: $error)
        .sheet(item: $setForm) { form in
            SetFormSheet(title: form.initial == nil ? language.text("Add set", "Ավելացնել մոտեցում") : language.text("Edit set", "Խմբագրել մոտեցումը"),
                         store: store, exercise: form.exercise.definition, index: form.index, initial: form.initial, language: language) { weight, amount, rir, style, level in
                errorMessage { try submit(form, weight: weight, amount: amount, rir: rir, style: style, level: level) }
            }
        }
        .exerciseTargetPicker(Binding(get: { changing?.definition }, set: { if $0 == nil { changing = nil } }), store: store, language: language) { target, exercise in
            if let changed { perform { try amendment.changeExercise(changed, to: ExerciseMatcher.link(exercise, to: target)) } }
        }
        .sheet(isPresented: $picking) {
            ExercisePickerSheet(store: store, language: language) { exercise in
                amendment.addExercise(exercise)
                picking = false
            }
        }
    }

    private var startDate: Binding<Date> {
        Binding(get: { amendment.draft.startedAt }, set: { date in perform { try amendment.reschedule(to: date) } })
    }

    private func exerciseSection(_ exercise: WorkoutExercise) -> some View {
        Section {
            ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                Button { setForm = SetForm(exercise: exercise, index: index + 1, mode: .edit(set)) } label: {
                    if set.isLogged {
                        LoggedSetRow(set: set, measure: store.measure(of: exercise.definition), language: language, index: index + 1)
                    } else {
                        Text(language.text("Set \(index + 1) · not logged", "Մոտեցում \(index + 1) · գրանցված չէ")).foregroundStyle(Color.secondaryText)
                    }
                }.buttonStyle(.plain)
                .rowActions(language, edit: { setForm = SetForm(exercise: exercise, index: index + 1, mode: .edit(set)) },
                            duplicate: set.isLogged && !set.needsReview ? { perform { try amendment.duplicateSet(set.id, in: exercise.id) } } : nil,
                            delete: { perform { try amendment.removeSet(set.id, from: exercise.id) } })
            }
            Button(language.text("Add set", "Ավելացնել մոտեցում"), systemImage: "plus") { addSet(to: exercise, isDrop: false) }
                .accessibilityIdentifier("amend-add-set")
        } header: {
            HStack {
                ExerciseHeader(store: store, exercise: exercise.definition, language: language)
                Spacer()
                ChangeExerciseButton(exercise: exercise.definition, language: language) { changing = exercise; changed = exercise.id }
                ExerciseOptionsButton(name: exercise.definition.name(language), language: language, options: options(for: exercise))
            }
        }
    }

    private func options(for exercise: WorkoutExercise) -> [PopoverOption] {
        let drop = PopoverOption(id: "exercise-drop-set", title: language.text("Add drop set", "Ավելացնել drop-սեթ"), symbol: "arrow.down.to.line") {
            addSet(to: exercise, isDrop: true)
        }
        return (exercise.canAddDropSet ? [drop] : []) + PopoverOption.order(of: exercise.id, in: amendment.draft.exercises, language, move: { offset in
            perform { try amendment.moveExercise(exercise.id, by: offset) }
        }, remove: {
            perform { try amendment.removeExercise(exercise.id) }
        })
    }

    private func addSet(to exercise: WorkoutExercise, isDrop: Bool) {
        setForm = SetForm(exercise: exercise, index: exercise.sets.count + 1, mode: .add(isDrop: isDrop))
    }

    private func submit(_ form: SetForm, weight: Double?, amount: Double, rir: Int?, style: SetStyle, level: Double?) throws {
        switch form.mode {
        case .add(let isDrop): try amendment.addSet(to: form.exercise.id, weightKg: weight, amount: amount, rir: rir, style: style, level: level, isDrop: isDrop)
        case .edit(let set): try amendment.editSet(set.id, in: form.exercise.id, weightKg: weight, amount: amount, rir: rir, style: style, level: level)
        }
    }

    private func save() {
        if store.apply(amendment) { dismiss() } else { error = store.errorMessage; store.errorMessage = nil }
    }

    private func perform(_ action: () throws -> Void) { error = errorMessage(action) }

    private func errorMessage(_ action: () throws -> Void) -> String? {
        do { try action(); return nil } catch { return error.userMessage }
    }
}
