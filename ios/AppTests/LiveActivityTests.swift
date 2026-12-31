import Foundation
import Testing
import TrainingCore
@testable import TrainingLog

/// A phone that treats Live Activities as badly as a real one can.
@MainActor
final class FakePhone: LiveActivitySystem {
    struct Refusal: LocalizedError { var errorDescription: String? { "Target is not foreground" } }

    var isAllowed = true
    var isAppInFront = true
    private(set) var onScreen: [UUID: LiveActivityController.Snapshot] = [:]
    private(set) var starts = 0
    private var gone: Set<UUID> = []

    func presence(of workoutID: UUID) -> LiveActivityPresence? { onScreen[workoutID] != nil ? .alive : gone.contains(workoutID) ? .gone : nil }
    func start(_ snapshot: LiveActivityController.Snapshot) throws {
        guard isAppInFront else { throw Refusal() }
        starts += 1
        onScreen[snapshot.workoutID] = snapshot
    }
    func update(_ snapshot: LiveActivityController.Snapshot) async -> Bool {
        // Other work gets its turn here, as it does while the real system answers.
        await Task.yield()
        guard onScreen[snapshot.workoutID] != nil else { return false }
        onScreen[snapshot.workoutID] = snapshot
        return true
    }
    /// iOS says the same about an activity that the app ended as about one that the user swiped away.
    func endAll(except workoutID: UUID?) async { takeAway { $0 != workoutID } }

    /// iOS loses an activity when the phone restarts or the app is installed again.
    func lose() { onScreen = [:] }
    /// It takes one away by itself after hours.
    func endByItself() { takeAway { _ in true } }
    func swipeAway() { takeAway { _ in true } }
    private func takeAway(_ which: (UUID) -> Bool) {
        gone.formUnion(onScreen.keys.filter(which))
        onScreen = onScreen.filter { !which($0.key) }
    }
}

@MainActor
struct LiveActivityControllerTests {
    private let phone = FakePhone()
    private let workout = UUID()
    private let controller: LiveActivityController

    init() { controller = LiveActivityController(system: phone) }

    private func snapshot(_ logged: Int = 0, of workout: UUID? = nil) -> LiveActivityController.Snapshot {
        .init(workoutID: workout ?? self.workout, startedAt: Date(timeIntervalSince1970: 0),
              state: .init(exercise: "Bench", detail: "Set 1", setID: nil, loggedSets: logged, totalSets: 4, restStart: nil, restEnd: nil, isHold: false, language: "en"))
    }

    @Test func `a workout appears, follows every set and leaves at the end`() async {
        await controller.show(snapshot())
        #expect(controller.status == .shown)
        await controller.show(snapshot(1))
        #expect(phone.onScreen[workout] == snapshot(1))
        #expect(phone.starts == 1, "A change does not start a second one")
        await controller.show(nil)
        #expect(phone.onScreen.isEmpty && controller.status == .idle)
    }

    @Test func `one that the system lost comes back when the app is opened`() async {
        await controller.show(snapshot())
        phone.lose()
        // Opening the app shows the same workout again, although nothing about it changed.
        await controller.show(snapshot())
        #expect(phone.onScreen[workout] == snapshot())
        #expect(controller.status == .shown)
    }

    @Test func `one that the system took away after hours comes back, because the user did not do it`() async {
        var time = Date.now
        let controller = LiveActivityController(system: phone, now: { time })
        await controller.show(snapshot())
        time += 9 * 3600
        phone.endByItself()
        await controller.show(snapshot(1))
        #expect(phone.onScreen[workout] == snapshot(1) && controller.status == .shown)
    }

    @Test func `turning it off and on again brings it back`() async {
        await controller.show(snapshot())
        await controller.show(nil)
        await controller.show(snapshot())
        #expect(phone.onScreen[workout] != nil && controller.status == .shown, "The app ended it, not the user")
    }

    @Test func `one refused in the background starts when the app is opened`() async {
        phone.isAppInFront = false
        await controller.show(snapshot())
        #expect(controller.status == .failed("Target is not foreground"), "The refusal is not kept secret")
        phone.isAppInFront = true
        await controller.show(snapshot())
        #expect(phone.onScreen[workout] != nil && controller.status == .shown)
    }

    @Test func `allowing it in the iPhone's settings during a workout is enough`() async {
        phone.isAllowed = false
        await controller.show(snapshot())
        #expect(phone.onScreen.isEmpty && controller.status == .off)
        phone.isAllowed = true
        await controller.show(snapshot())
        #expect(phone.onScreen[workout] != nil && controller.status == .shown)
    }

    @Test func `turning it off in the iPhone's settings is not taken for a swipe`() async {
        await controller.show(snapshot())
        phone.isAllowed = false
        phone.endByItself()
        await controller.show(snapshot())
        #expect(controller.status == .off)
        phone.isAllowed = true
        await controller.show(snapshot())
        #expect(phone.onScreen[workout] != nil && controller.status == .shown)
    }

    @Test func `one swiped away stays away for this workout, until the user wants it back`() async {
        await controller.show(snapshot())
        phone.swipeAway()
        await controller.show(snapshot(1))
        await controller.show(snapshot(2))
        #expect(phone.onScreen.isEmpty && controller.status == .removed)
        controller.forgetRemoval()
        await controller.show(snapshot(2))
        #expect(phone.onScreen[workout] == snapshot(2) && controller.status == .shown)
    }

    @Test func `swiping it away does not affect the next workout`() async {
        let next = UUID()
        await controller.show(snapshot())
        phone.swipeAway()
        await controller.show(snapshot(1))
        await controller.show(snapshot(of: next))
        #expect(Array(phone.onScreen.keys) == [next] && controller.status == .shown)
    }

    @Test func `turning it off and on again brings it back after a swipe`() async {
        await controller.show(snapshot())
        phone.swipeAway()
        await controller.show(snapshot(1))
        await controller.show(nil)
        await controller.show(snapshot(1))
        #expect(phone.onScreen[workout] != nil)
    }

    @Test func `a restarted app takes over the running one`() async {
        await controller.show(snapshot())
        let restarted = LiveActivityController(system: phone)
        await restarted.show(snapshot(1))
        #expect(phone.starts == 1 && phone.onScreen[workout] == snapshot(1) && restarted.status == .shown)
    }

    @Test func `changes in quick succession end with the last one`() async {
        await withTaskGroup(of: Void.self) { group in
            for logged in 0..<4 { group.addTask { await controller.show(snapshot(logged)) } }
        }
        await controller.show(snapshot(4))
        #expect(phone.onScreen[workout] == snapshot(4) && phone.starts == 1)
    }

    @Test func `the permission is known before a workout starts`() {
        phone.isAllowed = false
        controller.checkPermission()
        #expect(controller.status == .off)
        phone.isAllowed = true
        controller.checkPermission()
        #expect(controller.status == .idle)
    }
}

/// The same phone, driven by real workouts.
@MainActor
struct LiveActivityWorkoutTests {
    private let phone = FakePhone()
    private let store: WorkoutStore
    private let model: WorkoutSessionModel
    private let defaults: UserDefaults
    private var shown: WorkoutActivityAttributes.ContentState? { store.active.flatMap { phone.onScreen[$0.id] }?.state }

    init() throws {
        store = try WorkoutStore(repository: LocalWorkoutRepository(inMemory: true), catalog: WorkoutStore.bundledCatalog())
        defaults = try #require(UserDefaults(suiteName: "LiveActivityWorkoutTests-\(UUID().uuidString)"))
        model = WorkoutSessionModel(store: store, timer: RestTimerController(defaults: defaults, asksForAlerts: false), defaults: defaults, activity: LiveActivityController(system: phone))
    }

    private func start(_ id: String, sets: Int = 2) throws {
        let exercise = try #require(store.exercise(id))
        #expect(store.start())
        #expect(store.change { try $0.addExercise(exercise) })
        for _ in 1..<sets { #expect(store.change { try $0.addSet(to: $0.exercises[0].id) }) }
    }

    @Test func `it follows a workout from the first set to the end`() async throws {
        try start("bench")
        await model.syncActivity()
        #expect(shown?.exercise == "Barbell Bench Press" && shown?.totalSets == 2)
        #expect(shown?.setID == nil, "Without repetitions there is nothing to log")
        let first = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "60", amount: "8"), for: first.set.id)
        await model.syncActivity()
        #expect(shown?.setID == first.set.id.uuidString)
        // The button on the Lock Screen.
        try await model.logSet(id: first.set.id.uuidString)
        #expect(shown?.loggedSets == 1 && shown?.restEnd != nil && shown?.isHold == false)
        await model.extendRest()
        let end = try #require(shown?.restEnd)
        #expect(end.timeIntervalSinceNow > 90)
        await model.skipRest()
        #expect(shown != nil && shown?.restEnd == nil)
        try await model.logSet(id: try #require(model.nextSet).set.id.uuidString)
        #expect(shown?.loggedSets == 2 && shown?.exercise == nil, "All sets are logged")
        #expect(store.finishActiveWorkout() != nil)
        await model.syncActivity()
        #expect(phone.onScreen.isEmpty)
    }

    @Test func `a repeated tap on the Lock Screen logs one set`() async throws {
        try start("bench")
        let first = try #require(model.nextSet)
        model.keepDraft(SetDraft(weight: "60", amount: "8"), for: first.set.id)
        try await model.logSet(id: first.set.id.uuidString)
        try await model.logSet(id: first.set.id.uuidString)
        #expect(store.active?.loggedSets == 1)
    }

    @Test func `the switch in the app's settings takes effect at once`() async throws {
        try start("bench")
        await model.syncActivity()
        defaults.set(false, forKey: WorkoutPreference.showsLiveActivity)
        await model.syncActivity()
        #expect(phone.onScreen.isEmpty && model.activity.status == .idle)
        defaults.set(true, forKey: WorkoutPreference.showsLiveActivity)
        await model.syncActivity()
        #expect(shown != nil)
    }

    @Test func `a running hold is told apart from a rest`() async throws {
        try start("plank")
        model.timer.startHold(try #require(model.nextSet).set.id, seconds: 30, bothSides: false)
        await model.syncActivity()
        #expect(shown?.isHold == true && shown?.restEnd != nil)
        model.timer.cancel()
    }

    @Test func `the values fit into what the system accepts`() throws {
        // ActivityKit refuses more than 4 KB, and then shows nothing.
        let longest = store.builtInExercises.flatMap { [$0.en, $0.hy] }.max { $0.utf8.count < $1.utf8.count } ?? ""
        #expect(!longest.isEmpty)
        let state = WorkoutActivityAttributes.ContentState(exercise: longest, detail: String(repeating: "Մոտեցում ", count: 20), setID: UUID().uuidString, loggedSets: 99, totalSets: 99,
                                                           restStart: .now, restEnd: .now, isHold: true, language: "hy")
        let attributes = WorkoutActivityAttributes(workoutID: UUID().uuidString, startedAt: .now)
        #expect(try JSONEncoder().encode(state).count + JSONEncoder().encode(attributes).count < 4096)
    }
}
