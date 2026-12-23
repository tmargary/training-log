import XCTest
@testable import TrainingCore

final class WebParityTests: XCTestCase {
    private let press = ExerciseDefinition(id: "bench", en: "Bench", hy: "Bench", unit: .reps)
    private let start = Date(timeIntervalSince1970: 1_796_126_400)

    private func activeWorkout() throws -> WorkoutSession {
        var workout = WorkoutSession(startedAt: start)
        try workout.addExercise(press, at: start)
        let exercise = workout.exercises[0]
        try workout.logSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: 40, amount: 8, rir: 2, at: start.addingTimeInterval(600))
        return workout
    }

    func testUserInputAcceptsBothDecimalSeparators() {
        XCTAssertEqual(Double(userInput: " 72,5 "), 72.5)
        XCTAssertEqual(Double(userInput: "72.5"), 72.5)
        for text in ["", "abc", "nan", "inf"] { XCTAssertNil(Double(userInput: text)) }
    }

    func testExercisePreferencesKeepOtherSettingsAndReachThePlanner() throws {
        var data = TrainingData(collections: ["settings": .object(["inc": .object(["squat": .number(5)]), "startDate": .string("2026-12-01")])])
        try data.setExercisePreferences(ExercisePreferences(increment: 1.25, suggestLess: true), for: "bench")
        XCTAssertEqual(data.exercisePreferences(for: "bench"), ExercisePreferences(increment: 1.25, suggestLess: true))
        XCTAssertEqual(data.exercisePreferences(for: "squat").increment, 5)
        XCTAssertEqual(data.records("settings")["startDate"], .string("2026-12-01"))
        XCTAssertNoThrow(try SharedWorkoutPlanner().plan(data: data, checkIn: WorkoutCheckIn(), now: start))
        try data.setExercisePreferences(ExercisePreferences(), for: "bench")
        XCTAssertEqual(data.exercisePreferences(for: "bench"), ExercisePreferences())
        XCTAssertThrowsError(try data.setExercisePreferences(ExercisePreferences(increment: 50), for: "bench"))
    }

    func testVitalsReadWebTextAndRejectImplausibleValues() throws {
        var workout = try activeWorkout()
        workout.webRecord = .object(["bw": .string("81,4"), "sleep": .string("")])
        XCTAssertEqual(workout.bodyWeightKg, 81.4)
        XCTAssertNil(workout.sleepHours)
        let before = workout
        XCTAssertThrowsError(try workout.updateVitals(bodyWeightKg: 5, sleepHours: nil))
        XCTAssertThrowsError(try workout.updateVitals(bodyWeightKg: nil, sleepHours: 30))
        XCTAssertEqual(workout, before)
    }

    func testFinishingRecordsTheWeighInAndExportsVitals() throws {
        var workout = try activeWorkout()
        try workout.updateVitals(bodyWeightKg: 81.46, sleepHours: 7.5, at: start)
        var data = TrainingData(workouts: [workout])
        XCTAssertEqual(try data.finishActiveWorkout(at: start.addingTimeInterval(1800)), workout.id)
        let day = MetricService.day(start)
        XCTAssertEqual(data.records("weights")[day]?["kg"].number, 81.5)
        let record = try JSONDecoder().decode(JSONValue.self, from: BackupService().exportWeb(data))["sessions"][workout.id.uuidString]
        XCTAssertEqual(record["sleep"].number, 7.5)
        XCTAssertEqual(record["status"], .string("done"))
        XCTAssertThrowsError(try data.finishActiveWorkout())
    }

    func testStaleWorkoutsCanFinishAtTheirLastSet() throws {
        var workout = try activeWorkout()
        XCTAssertEqual(workout.lastActivity, start.addingTimeInterval(600))
        XCTAssertFalse(workout.isStale(at: start.addingTimeInterval(6 * 3600)))
        XCTAssertTrue(workout.isStale(at: start.addingTimeInterval(7 * 3600)))
        try workout.finish(at: workout.lastActivity)
        XCTAssertEqual(workout.finishedAt, start.addingTimeInterval(600))
        XCTAssertFalse(workout.isStale(at: start.addingTimeInterval(7 * 3600)))
    }
}
