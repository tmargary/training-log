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
        try data.setExercisePreferences(ExercisePreferences(increment: 1.25, bar: 15, suggestLess: true), for: "bench")
        XCTAssertEqual(data.exercisePreferences(for: "bench"), ExercisePreferences(increment: 1.25, bar: 15, suggestLess: true))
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

    func testPlateLoadingUsesLargestPlatesAndReportsWhatIsLeft() throws {
        let load = try XCTUnwrap(PlateLoading(total: 87.5, bar: 20))
        XCTAssertEqual(load.perSide, [25, 5, 2.5, 1.25])
        XCTAssertEqual(load.remainder, 0)
        XCTAssertEqual(PlateLoading(total: 20, bar: 20)?.perSide, [])
        XCTAssertEqual(PlateLoading(total: 61, bar: 20)?.remainder, 1)
        XCTAssertEqual(PlateLoading(total: 15, bar: 20)?.isLighterThanBar, true)
        XCTAssertNil(PlateLoading(total: 0, bar: 20))
        XCTAssertNil(PlateLoading(total: 700, bar: 20))
    }

    func testMuscleFilterPutsPrimaryExercisesFirst() throws {
        func profile(_ roles: [String: Double]) throws -> ExerciseProfile {
            let fields: [String: Any] = ["roles": roles, "pattern": "", "area": "", "demand": 1, "bodyweight": false, "dumbbell": false,
                "increment": 2.5, "noEstimate": false, "frames": [], "range": [8, 12], "formHy": "", "formEn": "", "mistakesHy": "", "mistakesEn": "", "video": ""]
            return try JSONDecoder().decode(ExerciseProfile.self, from: JSONSerialization.data(withJSONObject: fields))
        }
        let catalog = [("a_bench", "A Bench"), ("pushdown", "Pushdown"), ("squat", "Squat")].map { ExerciseDefinition(id: $0.0, en: $0.1, hy: $0.1, unit: .reps) }
        let profiles = ["a_bench": try profile(["chest": 1, "triceps": 0.5]), "pushdown": try profile(["triceps": 1]), "squat": try profile(["quads": 1])]
        XCTAssertEqual(ExerciseFilter(muscles: ["triceps"]).apply(to: catalog, profiles: profiles, language: .en).map(\.id), ["pushdown", "a_bench"])
        XCTAssertEqual(ExerciseFilter(query: "bench", muscles: ["triceps"]).apply(to: catalog, profiles: profiles, language: .en).map(\.id), ["a_bench"])
        XCTAssertEqual(ExerciseFilter(muscles: ["triceps", "chest"]).apply(to: catalog, profiles: profiles, language: .en).map(\.id), ["a_bench", "pushdown"], "An exercise for both comes first")
        XCTAssertEqual(ExerciseFilter(muscles: ["triceps", "quads"]).apply(to: catalog, profiles: profiles, language: .en).map(\.id), ["pushdown", "squat", "a_bench"], "One of the muscles is enough")
        XCTAssertEqual(ExerciseFilter().apply(to: catalog, profiles: [:], language: .en).count, 3)
    }

    func testSeriesAreChronologicalAndSkipMissingValues() {
        var data = TrainingData()
        data.setRecord(.object(["waist": .number(80)]), id: "2026-12-10", collection: "body")
        data.setRecord(.object(["waist": .number(82)]), id: "2026-12-01", collection: "body")
        data.setRecord(.object(["chest": .number(100)]), id: "2026-12-05", collection: "body")
        XCTAssertEqual(data.series(.body, field: "waist").map(\.value), [82, 80])
    }

    func testUnusualWeighInsAreFlaggedBySharedRules() throws {
        var data = TrainingData()
        for (day, kg) in [("2026-12-01", 80.0), ("2026-12-02", 80.2), ("2026-12-03", 86), ("2026-12-04", 80.1)] {
            data.setRecord(.object(["date": .string(day), "kg": .numeric(kg)]), id: day, collection: "weights")
        }
        let outliers = try SharedTrainingAnalytics().analyze(data, now: start.addingTimeInterval(20 * 86_400)).outliers
        XCTAssertEqual(Array(outliers.keys), ["2026-12-03"])
        XCTAssertEqual(outliers["2026-12-03"] ?? 0, 5.9, accuracy: 0.001)
    }

    func testManualDeloadReachesTheDashboardAndCanBeRemoved() throws {
        var data = TrainingData(collections: ["settings": .object(["nativeProfile": .object([
            "equipment": .string("gym"), "days": .string("3"), "start": .string(MetricService.day(start))
        ])])])
        let now = start.addingTimeInterval(8 * 86_400)
        let week = try XCTUnwrap(SharedTrainingDashboard().dashboard(data: data, now: now).program).week
        try data.setManualDeload(true, week: week)
        XCTAssertTrue(data.isManualDeload(week: week))
        let program = try XCTUnwrap(SharedTrainingDashboard().dashboard(data: data, now: now).program)
        XCTAssertTrue(program.deload)
        XCTAssertTrue(program.deloadWeeks.contains(week))
        try data.setManualDeload(false, week: week)
        XCTAssertFalse(try XCTUnwrap(SharedTrainingDashboard().dashboard(data: data, now: now).program).deload)
        XCTAssertThrowsError(try data.setManualDeload(true, week: 0))
    }
}
