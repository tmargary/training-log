import SwiftUI
import TrainingCore

/// A routine while it is made or changed. Nothing is stored before it is saved.
@MainActor
@Observable
final class RoutineDraft {
    private(set) var routine: OwnRoutine
    /// Typed by the user. Without it the routine is named after what it trains.
    var name: String
    var creator = WorkoutCreator.algorithm { didSet { if creator != oldValue { state = AIBuildState(isAsking: state.isAsking); error = nil } } }
    private(set) var state = AIBuildState()
    private(set) var isSuggesting = false
    private(set) var error: String?
    /// The name another AI gave.
    private var givenName: String?
    /// Counts the changes that make an answer on its way outdated.
    private var revision = 0

    init(_ routine: OwnRoutine) { self.routine = routine; name = routine.name }

    var isBusy: Bool { isSuggesting || state.isAsking }
    var exercises: [PlannedDay.Exercise] {
        get { routine.exercises }
        set { routine.exercises = newValue; revision += 1; isSuggesting = false }
    }

    func suggestedName(_ store: WorkoutStore, _ language: TrainingLanguage) -> String { givenName ?? store.title(for: routine.focus, language) }

    /// The exercises depend on the time and the focus, so another choice brings new ones.
    func choose(in store: WorkoutStore, _ change: (inout OwnRoutine) -> Void) {
        let before = (routine.minutes, routine.focus)
        change(&routine)
        guard before != (routine.minutes, routine.focus) else { return }
        givenName = nil
        state = AIBuildState(isAsking: state.isAsking)
        suggest(in: store)
    }

    func suggest(in store: WorkoutStore) {
        revision += 1
        let asked = revision, outline = outline, data = store.data, definitions = store.definitions
        isSuggesting = true
        error = nil
        Task {
            var found: [PlannedDay.Exercise]?, problem: String?
            do { found = try await inBackground { try WeekPlanner().suggest(for: outline, isRoutine: true, data: data, exercises: definitions) } }
            catch { problem = error.userMessage }
            // A newer request is still on its way, or the user changed the exercises.
            guard asked == revision else { return }
            isSuggesting = false
            error = problem
            if let found { routine.exercises = found }
        }
    }

    /// Asks Apple's model.
    func create(in store: WorkoutStore) async {
        guard !state.isAsking else { return }
        state = AIBuildState(isAsking: true)
        defer { state.isAsking = false }
        let outline = outline, data = store.data, definitions = store.definitions
        do {
            let request = try await inBackground { try WeekPlanner().request(for: outline, isRoutine: true, data: data, exercises: definitions) }
            let answer = try await AIWorkoutModel.choose(request.prompt, rules: data.coachingRules, isStretching: outline.isStretching)
            guard outline == self.outline else { return }
            exercises = request.exercises(picks: answer.picks)
            state.reason = answer.reason
        } catch { state.fail(error) }
    }

    /// Takes the routine of another AI's answer, with its name.
    func receive(_ text: String, in store: WorkoutStore) {
        var unknown: [String] = []
        let session = SessionExchange.parse(text)
        let made = session.flatMap { store.planned($0, on: "", asked: outline, unknown: &unknown) }
        state = AIBuildState(importFailed: made == nil, unknown: Array(Set(unknown)).sorted())
        guard let made else { return }
        exercises = made.exercises
        givenName = session.map { String($0.title.prefix(80)) }.flatMap { $0.isEmpty ? nil : $0 }
    }

    func save(in store: WorkoutStore, _ language: TrainingLanguage) -> Bool {
        var saved = routine
        let typed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.name = String((typed.isEmpty ? suggestedName(store, language) : typed).prefix(80))
        return store.updateData { try $0.setRoutine(saved) }
    }

    /// What the planner needs to know. A routine has no day.
    private var outline: PlannedDay { PlannedDay(day: "", groups: routine.groups, minutes: routine.minutes, isStretching: routine.isStretching) }
}

/// Makes a routine with the algorithm, Apple's model or another AI, or changes one.
@MainActor
struct RoutineEditor: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    private let isNew: Bool
    @State private var draft: RoutineDraft
    @State private var isPicking = false
    @State private var destination: TrainingDestination?
    @Environment(\.dismiss) private var dismiss

    init(store: WorkoutStore, language: TrainingLanguage, routine: OwnRoutine) {
        self.store = store; self.language = language; isNew = routine.name.isEmpty
        _draft = State(initialValue: RoutineDraft(routine))
    }

    var body: some View {
        NavigationStack {
            List {
                Section(language.text("Name", "Անուն")) {
                    TextField(draft.suggestedName(store, language), text: $draft.name).submitLabel(.done).accessibilityIdentifier("routine-name")
                }
                Section {
                    WorkoutChoices(minutes: minutes, focus: focus, language: language)
                } footer: { Text(language.text("Another choice here picks new exercises.", "Այստեղ այլ ընտրությունը բերում է նոր վարժություններ։")) }
                Section {
                    WorkoutBuilder(store: store, creator: $draft.creator, state: draft.state, language: language,
                                   createTitle: language.text("Create routine", "Կազմել ծրագիրը"), ask: .routine(draft.routine),
                                   create: { Task { await draft.create(in: store) } }, receive: { draft.receive($0, in: store) })
                        .listRowSeparator(.hidden)
                } header: { Text(language.text("Build it with", "Ինչով կազմել")) } footer: {
                    if let error = draft.error { Text(error).foregroundStyle(.red) }
                }
                PlannedExercisesSection(store: store, exercises: $draft.exercises, destination: $destination, isPicking: $isPicking, isBusy: draft.isBusy,
                                        footer: language.text("Hold and drag to reorder, swipe to remove. Weights are chosen each time you start it.",
                                                              "Պահիր և քաշիր՝ դասավորելու, սահեցրու՝ հեռացնելու համար։ Քաշերն ընտրվում են ամեն անգամ՝ սկսելիս։"),
                                        language: language, suggest: draft.creator == .algorithm ? { draft.suggest(in: store) } : nil)
            }
            .navigationTitle(isNew ? language.text("New routine", "Նոր ծրագիր") : language.text("Edit routine", "Խմբագրել ծրագիրը")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Չեղարկել")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.text("Save", "Պահպանել")) { if draft.save(in: store, language) { dismiss() } }
                        .disabled(draft.exercises.isEmpty || draft.isBusy).accessibilityIdentifier("save-routine")
                }
            }
            .opensTraining($destination, store: store, language: language)
            .sheet(isPresented: $isPicking) {
                ExercisePickerSheet(store: store, language: language) { exercise in
                    isPicking = false
                    draft.exercises.add(exercise)
                }
            }
        }
        // Swiping down would lose the routine without a word.
        .interactiveDismissDisabled()
        .task { if draft.exercises.isEmpty { draft.suggest(in: store) } }
    }

    private var minutes: Binding<Int> {
        Binding(get: { draft.routine.minutes }, set: { new in draft.choose(in: store) { $0.minutes = new } })
    }

    private var focus: Binding<WorkoutFocus> {
        let usual = store.data.trainingPreferences.minutes
        return Binding(get: { draft.routine.focus }, set: { new in draft.choose(in: store) { $0.setFocus(new, usualMinutes: usual) } })
    }
}
