import XCTest
@testable import TrainingCore

final class WorkoutAmendmentTests: XCTestCase {
    private let press = ExerciseDefinition(id: "machine_press", en: "Machine Chest Press", hy: "Press", unit: .reps)
    private let plank = ExerciseDefinition(id: "plank", en: "Plank", hy: "Plank", unit: .s)
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private var now: Date { start.addingTimeInterval(10 * 86_400) }

    private func finishedWorkout() throws -> WorkoutSession {
        var workout = WorkoutSession(startedAt: start)
        try workout.addExercise(press, at: start)
        let exercise = workout.exercises[0]
        try workout.logSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: 40, amount: 8, rir: 2, at: start.addingTimeInterval(600))
        try workout.finish(at: start.addingTimeInterval(1800))
        return workout
    }

    func testOnlyFinishedWorkoutsCanBeAmended() {
        XCTAssertThrowsError(try WorkoutAmendment(WorkoutSession())) { XCTAssertEqual($0 as? WorkoutError, .notFinished) }
    }

    func testEditsStayInTheDraft() throws {
        let workout = try finishedWorkout()
        var amendment = try WorkoutAmendment(workout)
        XCTAssertFalse(amendment.hasChanges)
        try amendment.editSet(workout.exercises[0].sets[0].id, in: workout.exercises[0].id, weightKg: 45, amount: 6, rir: 1, at: now)
        XCTAssertTrue(amendment.hasChanges)
        XCTAssertEqual(amendment.original, workout)
        let set = try amendment.result().exercises[0].sets[0]
        XCTAssertEqual(set.weightKg, 45)
        XCTAssertEqual(set.loggedAt, start.addingTimeInterval(600), "Correcting a value keeps when it was performed")
    }

    func testDuplicatedSetFollowsTheOriginalAndKeepsItsDay() throws {
        let workout = try finishedWorkout()
        let exercise = workout.exercises[0]
        var amendment = try WorkoutAmendment(workout)
        try amendment.duplicateSet(exercise.sets[0].id, in: exercise.id, at: now)
        let sets = try amendment.result().exercises[0].sets
        XCTAssertEqual(sets.map(\.weightKg), [40, 40])
        XCTAssertEqual(sets.map(\.amount), [8, 8])
        XCTAssertEqual(sets[1].loggedAt, sets[0].loggedAt)
        XCTAssertNotEqual(sets[1].id, sets[0].id)
    }

    func testDuplicatingInALiveWorkoutLogsNowAndNeedsALoggedSet() throws {
        var workout = WorkoutSession(startedAt: start)
        try workout.addExercise(press, at: start)
        let exercise = workout.exercises[0]
        XCTAssertThrowsError(try workout.duplicateSet(exerciseID: exercise.id, setID: exercise.sets[0].id, at: now))
        try workout.logSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: 40, amount: 8, rir: 2, at: start)
        try workout.addSet(to: exercise.id, at: start)
        let copy = try workout.duplicateSet(exerciseID: exercise.id, setID: exercise.sets[0].id, at: now)
        XCTAssertEqual(workout.exercises[0].sets[1].id, copy)
        XCTAssertEqual(workout.exercises[0].sets[1].loggedAt, now)
        XCTAssertFalse(workout.exercises[0].sets[2].isLogged, "The pending set stays last")
    }

    func testAddedSetsUseFinishTimeAndStayAheadOfDropSets() throws {
        let workout = try finishedWorkout()
        let id = workout.exercises[0].id
        var amendment = try WorkoutAmendment(workout)
        try amendment.addSet(to: id, weightKg: 30, amount: 10, rir: nil, isDrop: true, at: now)
        try amendment.addSet(to: id, weightKg: 42, amount: 8, rir: 1, at: now)
        let sets = try amendment.result().exercises[0].sets
        XCTAssertEqual(sets.map(\.isDrop), [false, false, true])
        XCTAssertEqual(sets[1].loggedAt, workout.finishedAt)
        XCTAssertEqual(try amendment.result().status, .completed)
    }

    func testInvalidSetsNeverChangeTheDraft() throws {
        let workout = try finishedWorkout()
        var amendment = try WorkoutAmendment(workout)
        XCTAssertThrowsError(try amendment.addSet(to: workout.exercises[0].id, weightKg: -1, amount: 8, rir: nil))
        XCTAssertThrowsError(try amendment.addSet(to: UUID(), weightKg: 10, amount: 8, rir: nil))
        XCTAssertFalse(amendment.hasChanges)
        amendment.addExercise(plank)
        let added = try XCTUnwrap(amendment.draft.exercises.last)
        XCTAssertThrowsError(try amendment.addSet(to: added.id, weightKg: nil, amount: 30, rir: nil, isDrop: true)) {
            XCTAssertEqual($0 as? WorkoutError, .invalidDrop)
        }
    }

    func testExercisesWithoutSetsAreNotStored() throws {
        var amendment = try WorkoutAmendment(finishedWorkout())
        amendment.addExercise(plank)
        XCTAssertEqual(try amendment.result().exercises.map(\.definition.id), ["machine_press"])
        try amendment.addSet(to: XCTUnwrap(amendment.draft.exercises.last).id, weightKg: nil, amount: 45, rir: nil)
        XCTAssertEqual(try amendment.result().exercises.map(\.definition.id), ["machine_press", "plank"])
    }

    func testLastLoggedSetCannotBeRemoved() throws {
        let workout = try finishedWorkout()
        var amendment = try WorkoutAmendment(workout)
        XCTAssertThrowsError(try amendment.removeSet(workout.exercises[0].sets[0].id, from: workout.exercises[0].id))
        XCTAssertThrowsError(try amendment.removeExercise(workout.exercises[0].id))
        XCTAssertFalse(amendment.hasChanges)
    }

    func testReschedulingShiftsEveryTimestampAndRejectsTheFuture() throws {
        let workout = try finishedWorkout()
        var amendment = try WorkoutAmendment(workout)
        XCTAssertThrowsError(try amendment.reschedule(to: now, now: now)) { XCTAssertEqual($0 as? WorkoutError, .futureDate) }
        XCTAssertFalse(amendment.hasChanges)
        let target = start.addingTimeInterval(-86_400)
        try amendment.reschedule(to: target, now: now)
        let moved = try amendment.result()
        XCTAssertEqual(moved.startedAt, target)
        XCTAssertEqual(moved.finishedAt, target.addingTimeInterval(1800))
        XCTAssertEqual(moved.exercises[0].sets[0].loggedAt, target.addingTimeInterval(600))
        XCTAssertEqual(try JSONDecoder().decode(WorkoutSession.self, from: JSONEncoder().encode(moved)), moved)
    }

    func testRescheduledWebWorkoutExportsNewDatesAndKeepsUnknownFields() throws {
        let source = Data(#"{"app":"w26","version":1,"sessions":{"a":{"id":"a","date":"2026-12-01","status":"done","sleep":7,"startedAt":1796126300000,"finishedAt":1796126350000,"exercises":[{"ex":"bench","sets":[{"done":true,"w":30,"r":8,"at":1796126330000,"custom":"keep"}]}]}}}"#.utf8)
        let service = BackupService()
        var data = try service.preview(source, existing: TrainingData(), catalog: []).after
        var amendment = try WorkoutAmendment(data.workouts[0])
        let target = data.workouts[0].startedAt.addingTimeInterval(-3 * 86_400)
        try amendment.reschedule(to: target, now: now)
        data.workouts[0] = try amendment.result()
        let record = try JSONDecoder().decode(JSONValue.self, from: service.exportWeb(data))["sessions"]["a"]
        let set = try XCTUnwrap(record["exercises"].array?.first?["sets"].array?.first)
        XCTAssertEqual(record["date"], .string(MetricService.day(target)))
        XCTAssertEqual(record["startedAt"].number ?? 0, 1_796_126_300_000 - 3 * 86_400_000, accuracy: 1)
        XCTAssertEqual(set["at"].number ?? 0, 1_796_126_330_000 - 3 * 86_400_000, accuracy: 1)
        XCTAssertEqual(record["sleep"], .number(7))
        XCTAssertEqual(set["custom"], .string("keep"))
    }
}
