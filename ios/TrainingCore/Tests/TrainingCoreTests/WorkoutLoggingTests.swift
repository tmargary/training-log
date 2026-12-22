import XCTest
@testable import TrainingCore

final class WorkoutLoggingTests: XCTestCase {
    private let press = ExerciseDefinition(id: "bench", en: "Bench", hy: "Bench", unit: .reps)
    private let row = ExerciseDefinition(id: "seated_row", en: "Row", hy: "Row", unit: .reps)
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let logging = WorkoutLogging()

    func testSupersetRoundsAndDropSetsSurviveExportAndGuideRest() throws {
        var workout = WorkoutSession(startedAt: now)
        try workout.addExercise(press)
        try workout.addExercise(row)
        let a = workout.exercises[0].id, b = workout.exercises[1].id
        try workout.addSet(to: a)
        try workout.addSet(to: b)
        try workout.groupWithNext(a)
        try workout.addDropSet(to: a)
        let positions = logging.positions(in: workout)
        XCTAssertEqual(positions.map(\.exerciseID), [a, b, a, a, b])
        XCTAssertTrue(positions[3].drop)
        let expectedRest: [Int?] = [20, 90, nil, 20, nil]
        for (position, rest) in zip(positions, expectedRest) {
            XCTAssertEqual(logging.next(in: workout)?.setID, position.setID)
            try workout.logSet(exerciseID: position.exerciseID, setID: position.setID, weightKg: 40, amount: 8, rir: 2, at: now.addingTimeInterval(Double(workout.loggedSets)))
            XCTAssertEqual(logging.rest(after: position.setID, in: workout), rest)
        }
        let restored = try JSONDecoder().decode(WorkoutSession.self, from: JSONEncoder().encode(workout))
        XCTAssertEqual(logging.positions(in: restored), positions)
        XCTAssertEqual(logging.volume(restored), 1600)
        let backup = try BackupService().exportWeb(TrainingData(workouts: [workout]))
        let imported = try BackupService().preview(backup, existing: TrainingData(), catalog: [press, row]).after.workouts[0]
        XCTAssertEqual(imported.exercises[0].groupID, imported.exercises[1].groupID)
        XCTAssertTrue(imported.exercises[0].sets.last!.isDrop)
        XCTAssertThrowsError(try workout.replaceExercise(a, with: row))
    }

    func testPrefillUsesHistoryAndDropDoesNotCountAsLogged() throws {
        var past = WorkoutSession(startedAt: now.addingTimeInterval(-86400))
        try past.addExercise(press)
        try past.logSet(exerciseID: past.exercises[0].id, setID: past.exercises[0].sets[0].id, weightKg: 40, amount: 10, rir: 2, at: past.startedAt)
        try past.finish(at: past.startedAt.addingTimeInterval(60))
        var workout = WorkoutSession(startedAt: now)
        try workout.addExercise(press)
        let a = workout.exercises[0].id
        let previous = logging.previousSets(for: workout.exercises[0], in: workout, history: [past])
        let entry = logging.entry(for: workout.exercises[0], index: 0, previous: previous)
        XCTAssertEqual(entry.weight, 40)
        XCTAssertEqual(entry.amount, 10)
        XCTAssertEqual(workout.loggedSets, 0)
        try workout.logSet(exerciseID: a, setID: workout.exercises[0].sets[0].id, weightKg: 40, amount: 10, rir: 2)
        try workout.addDropSet(to: a)
        let drop = logging.entry(for: workout.exercises[0], index: 1, previous: previous)
        XCTAssertEqual(drop.weight, 30)
        XCTAssertEqual(drop.amount, 8)
        XCTAssertEqual(workout.loggedSets, 1)
        try workout.addSet(to: a)
        XCTAssertTrue(workout.exercises[0].sets.last!.isDrop)
    }
}
