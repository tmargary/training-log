import Foundation
import Testing
import TrainingCore
@testable import TrainingLog

@MainActor
struct WorkoutSessionModelTests {
    private let store: WorkoutStore
    private let model: WorkoutSessionModel
    private let defaults: UserDefaults

    init() throws {
        store = try WorkoutStore(repository: LocalWorkoutRepository(inMemory: true), catalog: WorkoutStore.bundledCatalog())
        let defaults = try #require(UserDefaults(suiteName: "WorkoutSessionModelTests-\(UUID().uuidString)"))
        self.defaults = defaults
        model = WorkoutSessionModel(store: store, timer: RestTimerController(defaults: defaults, asksForAlerts: false), defaults: defaults)
    }

    private func startWorkout(sets: Int) throws {
        #expect(store.start())
        let exercise = try #require(store.exercise("machine_press"))
        // The store accepts one change at a time.
        #expect(store.change { try $0.addExercise(exercise) })
        for _ in 1..<sets { #expect(store.change { try $0.addSet(to: $0.exercises[0].id) }) }
    }

    @Test func `needs a workout`() {
        #expect(throws: WorkoutSessionModel.ActionError.noWorkout) { try model.logNextSet() }
        #expect(model.snapshot == nil)
    }

    @Test func `does not guess missing values`() throws {
        try startWorkout(sets: 1)
        #expect(model.snapshot?.state.setID == nil)
        #expect(throws: WorkoutSessionModel.ActionError.needsValues) { try model.logNextSet() }
    }

    @Test func `logs typed values and starts the rest`() throws {
        try startWorkout(sets: 2)
        let next = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "42.5", amount: "8", rir: 1), for: next.set.id)
        try model.logNextSet(expected: next.set.id)
        let logged = try #require(store.active?.exercises[0].sets[0])
        #expect(logged.weightKg == 42.5)
        #expect(logged.amount == 8)
        #expect(logged.rir == 1)
        #expect(model.timer.deadline != nil)
    }

    @Test func `a repeated tap logs only one set`() throws {
        try startWorkout(sets: 3)
        let first = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "40", amount: "8"), for: first.set.id)
        try model.logNextSet(expected: first.set.id)
        try model.logNextSet(expected: first.set.id)
        #expect(store.active?.loggedSets == 1)
        #expect(model.snapshot?.state.loggedSets == 1)
        #expect(model.snapshot?.state.setID == model.nextSet?.set.id.uuidString)
    }

    @Test func `typed values and the rest survive a restart`() throws {
        try startWorkout(sets: 2)
        let first = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "40", amount: "8"), for: first.set.id)
        try model.logNextSet()
        let second = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "42.5", amount: "6"), for: second.set.id)

        let reopened = WorkoutSessionModel(store: store, timer: RestTimerController(defaults: defaults, asksForAlerts: false), defaults: defaults)
        #expect(reopened.nextSet?.weight == 42.5)
        #expect(reopened.nextSet?.amount == 6)
        #expect(reopened.draft(for: first.set.id) == nil)
        let deadline = try #require(reopened.timer.deadline), original = try #require(model.timer.deadline)
        #expect(abs(deadline.timeIntervalSince(original)) < 1)
        reopened.timer.attach(to: store.active)
        #expect(reopened.timer.deadline != nil)
    }

    @Test func `repeating a workout keeps its exercises, set counts and supersets`() throws {
        let names = store.catalog.filter { $0.unit == .reps }.prefix(3)
        #expect(store.start())
        for exercise in names { #expect(store.change { try $0.addExercise(exercise) }) }
        let first = try #require(store.active?.exercises.first)
        #expect(store.change { try $0.addSet(to: first.id) })
        #expect(store.change { try $0.groupWithNext(first.id) })
        while let next = model.nextSet { #expect(model.log(next.set.id, in: next.exercise.id, weight: 20, amount: 8, rir: nil)) }
        let id = try #require(store.finishActiveWorkout())

        #expect(store.startRepeating(try #require(store.completed.first { $0.id == id })))
        let repeated = try #require(store.active)
        #expect(repeated.exercises.map(\.definition.id) == names.map(\.id))
        #expect(repeated.exercises.map(\.sets.count) == [2, 1, 1])
        #expect(repeated.loggedSets == 0)
        #expect(repeated.exercises[0].groupID != nil && repeated.exercises[0].groupID == repeated.exercises[1].groupID)
        #expect(repeated.exercises[2].groupID == nil)
        #expect(model.nextSet?.weight == 20)
    }

    @Test func `reports when everything is logged`() throws {
        try startWorkout(sets: 1)
        let next = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "40", amount: "8"), for: next.set.id)
        try model.logNextSet()
        #expect(throws: WorkoutSessionModel.ActionError.nothingToLog) { try model.logNextSet() }
    }
}
