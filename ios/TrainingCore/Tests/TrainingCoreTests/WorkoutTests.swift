import XCTest
@testable import TrainingCore

final class WorkoutTests: XCTestCase {
    private let press = ExerciseDefinition(id: "machine_press", en: "Machine Chest Press", hy: "Կրծքի մամլում մեքենայում", unit: .reps)
    private let plank = ExerciseDefinition(id: "plank", en: "Plank", hy: "Պլանկ", unit: .s)
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testLoggingAndFinishingPreservesIdentityAndValues() throws {
        var session = WorkoutSession(startedAt: now)
        try session.addExercise(press, at: now)
        let exercise = session.exercises[0]
        try session.logSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: 25.5, amount: 10, rir: 2, at: now)
        try session.addSet(to: exercise.id, at: now)
        try session.finish(at: now.addingTimeInterval(60))
        XCTAssertEqual(session.status, .completed)
        XCTAssertEqual(session.loggedSets, 1)
        XCTAssertEqual(session.totalSets, 2)
        XCTAssertEqual(session.exercises[0].sets[0].weightKg, 25.5)
        XCTAssertEqual(session.exercises[0].sets[0].id, exercise.sets[0].id)
        let restored = try JSONDecoder().decode(WorkoutSession.self, from: JSONEncoder().encode(session))
        XCTAssertEqual(restored, session)
        XCTAssertThrowsError(try session.addExercise(press)) { XCTAssertEqual($0 as? WorkoutError, .finished) }
    }

    func testInvalidInputNeverMutatesTheSession() throws {
        var session = WorkoutSession(startedAt: now)
        try session.addExercise(press)
        let exercise = session.exercises[0]
        let original = session
        for (weight, amount, rir) in [(Double.nan, 8.0, 2), (-1, 8, 2), (10, 0, 2), (10, 8.5, 2), (10, 8, 5)] {
            XCTAssertThrowsError(try session.logSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: weight, amount: amount, rir: rir))
            XCTAssertEqual(session, original)
        }
        XCTAssertThrowsError(try session.finish()) { XCTAssertEqual($0 as? WorkoutError, .emptyWorkout) }
    }

    func testUndoingASetKeepsItsValuesAndForgetsItsTime() throws {
        var session = WorkoutSession(startedAt: now)
        try session.addExercise(press, at: now)
        let exercise = session.exercises[0], set = exercise.sets[0]
        XCTAssertThrowsError(try session.undoSet(exerciseID: exercise.id, setID: set.id)) { XCTAssertEqual($0 as? WorkoutError, .missingSet) }
        try session.logSet(exerciseID: exercise.id, setID: set.id, weightKg: 25, amount: 10, rir: 2, style: .wide, at: now)
        session.exercises[0].sets[0].webRecord = .object(["at": .number(1), "done": .bool(true), "style": .string("wide")])
        try session.undoSet(exerciseID: exercise.id, setID: set.id, at: now)
        let undone = session.exercises[0].sets[0]
        XCTAssertEqual(undone.id, set.id)
        XCTAssertFalse(undone.isLogged)
        XCTAssertEqual(session.loggedSets, 0)
        XCTAssertEqual([undone.weightKg, undone.amount], [25, 10])
        XCTAssertEqual(undone.webRecord, .object(["style": .string("wide")]))
        XCTAssertEqual(WorkoutLogging().next(in: session)?.setID, set.id)

        try session.logSet(exerciseID: exercise.id, setID: set.id, weightKg: 25, amount: 9, rir: nil, at: now)
        try session.finish(at: now)
        XCTAssertThrowsError(try session.undoSet(exerciseID: exercise.id, setID: set.id)) { XCTAssertEqual($0 as? WorkoutError, .finished) }
    }

    func testTimedExercisesDoNotRequireWeight() throws {
        var session = WorkoutSession(startedAt: now)
        try session.addExercise(plank)
        let exercise = session.exercises[0]
        try session.logSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: nil, amount: 45, rir: nil)
        XCTAssertNil(session.exercises[0].sets[0].weightKg)
        XCTAssertEqual(session.exercises[0].sets[0].amount, 45)
    }

    func testWritePolicyRejectsCompetingDraftsAndStaleRevisions() throws {
        let original = WorkoutSession(startedAt: now)
        XCTAssertNoThrow(try WorkoutWritePolicy.validate(original, against: []))
        XCTAssertThrowsError(try WorkoutWritePolicy.validate(WorkoutSession(), against: [original]))
        var changed = original
        try changed.addExercise(press)
        XCTAssertNoThrow(try WorkoutWritePolicy.validate(changed, against: [original]))
        XCTAssertThrowsError(try WorkoutWritePolicy.validate(original, against: [changed]))
        XCTAssertNoThrow(try WorkoutWritePolicy.validate(changed, against: [changed]))
    }

    func testWritePolicyRejectsModifyingCompletedRecords() throws {
        var original = WorkoutSession(startedAt: now)
        try original.addExercise(press)
        let exercise = original.exercises[0]
        try original.logSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: 0, amount: 8, rir: nil)
        let active = original
        try original.finish()
        XCTAssertThrowsError(try WorkoutWritePolicy.validate(active, against: [original]))
        XCTAssertNoThrow(try WorkoutWritePolicy.validate(original, against: [original]))
    }

    func testSevenDaySummaryAndBilingualSearch() throws {
        var session = WorkoutSession(startedAt: now.addingTimeInterval(-30))
        try session.addExercise(press)
        let exercise = session.exercises[0]
        try session.logSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: 20, amount: 8, rir: 3)
        try session.finish(at: now)
        XCTAssertEqual(WorkoutSummary(sessions: [session], now: now).loggedSets, 1)
        XCTAssertEqual(WorkoutSummary(sessions: [session], now: now.addingTimeInterval(8 * 86400)).completed, 0)
        XCTAssertTrue(press.matches("chest machine"))
        XCTAssertTrue(press.matches("Կրծքի"))
        XCTAssertFalse(press.matches("squat"))
    }
}
