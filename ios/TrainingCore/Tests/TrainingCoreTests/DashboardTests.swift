import XCTest
@testable import TrainingCore

final class DashboardTests: XCTestCase {
    private let now = ISO8601DateFormatter().date(from: "2026-12-22T12:00:00Z")!
    private let service = SharedTrainingDashboard()

    private func data(profile: Bool) throws -> TrainingData {
        let source = Data(#"{"app":"w26","version":1,"sessions":{"a":{"id":"a","day":"A","status":"done","date":"2026-12-14","startedAt":1797238800000,"finishedAt":1797242400000,"exercises":[{"ex":"bench","sets":[{"done":true,"w":30,"r":8,"rir":2,"at":1797240000000}]}]},"b":{"id":"b","day":"A","status":"done","date":"2026-12-21","startedAt":1797843600000,"finishedAt":1797847200000,"exercises":[{"ex":"bench","sets":[{"done":true,"w":36,"r":8,"rir":2,"at":1797844800000},{"done":false}]}]}}}"#.utf8)
        var data = try BackupService().preview(source, existing: TrainingData(), catalog: []).after
        if profile {
            data.collections["settings"] = .object(["nativeProfile": .object([
                "equipment": .string("gym"), "days": .string("3"), "start": .string("2026-12-07")
            ])])
        }
        return data
    }

    func testEmptyDashboardHasNoProgramOrAverages() throws {
        let result = try service.dashboard(data: TrainingData(), now: now)
        XCTAssertNil(result.program)
        XCTAssertNil(result.weightAverage)
        XCTAssertNil(result.lastWorkout)
        XCTAssertTrue(result.credits.values.allSatisfy { $0 == 0 })
        XCTAssertGreaterThan(result.nextChange, now.timeIntervalSince1970 * 1000)
    }

    func testOwnExercisesKeepTheirPictures() throws {
        let library = ExerciseLibraryService(), picture = ExerciseLibraryService.picturePrefix + "AAAA"
        var data = TrainingData()
        data.setRecord(try library.record(name: "Stone", armenian: "", unit: .reps, note: "", media: "", pictures: [picture, picture]), id: "custom-stone", collection: "exercises")
        XCTAssertEqual(data.ownProfiles()["custom-stone"]?.frames, [picture, picture])
        XCTAssertEqual(data.ownProfiles()["custom-stone"]?.roles, [:])
        XCTAssertThrowsError(try library.record(name: "Stone", armenian: "", unit: .reps, note: "", media: "", pictures: ["https://example.com/a.jpg"]))
        XCTAssertThrowsError(try library.record(name: "Stone", armenian: "", unit: .reps, note: "", media: "", pictures: Array(repeating: picture, count: 7)))
    }

    func testMusclesOfOwnExercisesCount() throws {
        let source = #"{"app":"w26","version":1,"sessions":{"a":{"id":"a","status":"done","date":"2026-12-21","startedAt":1797843600000,"finishedAt":1797847200000,"exercises":[{"ex":"custom-stone","sets":[{"done":true,"w":60,"r":5,"at":1797844800000}]}]}},"exercises":{"custom-stone":{"name":"Atlas Stone"}}}"#
        var data = try BackupService().preview(Data(source.utf8), existing: TrainingData(), catalog: []).after
        let before = try service.dashboard(data: data, now: now)
        XCTAssertEqual(before.unmapped.count, 1)
        XCTAssertTrue(data.ownProfiles().isEmpty)

        let muscles = ["glutes": 1, "lowerBack": 1, "forearms": 0.5]
        let library = ExerciseLibraryService(), old = data.records("exercises")["custom-stone"] ?? .null
        data.setRecord(try library.record(name: "Atlas Stone", armenian: "", unit: .reps, note: "", media: "", muscles: muscles, original: old), id: "custom-stone", collection: "exercises")
        XCTAssertEqual(data.chosenMuscles(of: "custom-stone"), muscles)
        XCTAssertEqual(data.ownProfiles()["custom-stone"]?.roles, muscles)
        let result = try service.dashboard(data: data, now: now)
        XCTAssertTrue(result.unmapped.isEmpty)
        XCTAssertEqual(result.credits["glutes"], 1)
        XCTAssertEqual(result.credits["forearms"], 0.5)
        XCTAssertEqual(try service.completion(data: data, workout: data.workouts[0], now: now).roles, muscles)

        // The app's own exercises keep their muscles, whatever a record says.
        var bench = try self.data(profile: false)
        bench.setRecord(.object(["name": .string("Bench"), "muscles": .object(["calves": .number(1)])]), id: "bench", collection: "exercises")
        let known = try service.dashboard(data: bench, now: now)
        XCTAssertEqual(known.credits["chest"], 1)
        XCTAssertEqual(known.credits["calves"] ?? 0, 0)
    }

    func testDashboardReportsProgramCoverageAndRecentWeights() throws {
        var data = try data(profile: true)
        for (date, kg) in [("2026-12-01", 90.0), ("2026-12-15", 80.0), ("2026-12-21", 82.0), ("2026-12-30", 10.0)] {
            data.setRecord(.object(["date": .string(date), "kg": .numeric(kg)]), id: date, collection: "weights")
        }
        let result = try service.dashboard(data: data, now: now)
        let program = try XCTUnwrap(result.program)
        XCTAssertEqual(program.week, 3)
        XCTAssertEqual(program.completed, 1)
        XCTAssertEqual(program.target, 3)
        XCTAssertEqual(program.weightChange ?? 0, 2, accuracy: 0.0001)
        XCTAssertEqual(program.milestones.map(\.date), program.milestones.map(\.date).sorted())
        XCTAssertTrue(program.milestones.allSatisfy { $0.days >= 0 })
        XCTAssertEqual(result.weightAverage ?? 0, 81, accuracy: 0.0001, "Old and future weigh-ins are excluded")
        XCTAssertEqual(result.lastWorkout, "2026-12-21")
        XCTAssertEqual(result.credits["chest"], 1)
        XCTAssertEqual(result.credits["triceps"], 0.5)
    }

    func testCompletionComparesWithPreviousRoutineAndFindsRecord() throws {
        let data = try data(profile: true)
        let workout = try XCTUnwrap(data.workouts.first { $0.webRecord?["id"].string == "b" })
        let result = try service.completion(data: data, workout: workout, now: now)
        XCTAssertGreaterThan(result.volume, 0)
        XCTAssertEqual(result.volumeChange ?? 0, 20, accuracy: 0.0001)
        XCTAssertEqual(result.records.map(\.ex), ["bench"])
        XCTAssertGreaterThan(try XCTUnwrap(result.records.first).now, try XCTUnwrap(result.records.first).prev)
        XCTAssertEqual(result.roles["chest"], 1)
        XCTAssertEqual(result.week, 3)
        XCTAssertEqual(result.target, 3)
    }

    func testCompletionSupportsNativeWorkoutWithoutProfile() throws {
        var workout = WorkoutSession(startedAt: now.addingTimeInterval(-3600))
        try workout.addExercise(ExerciseDefinition(id: "bench", en: "Bench", hy: "Bench", unit: .reps))
        let exercise = try XCTUnwrap(workout.exercises.first)
        try workout.logSet(exerciseID: exercise.id, setID: XCTUnwrap(exercise.sets.first).id, weightKg: 20, amount: 8, rir: 2, at: now.addingTimeInterval(-60))
        try workout.finish(at: now)
        let result = try service.completion(data: TrainingData(workouts: [workout]), workout: workout, now: now)
        XCTAssertGreaterThan(result.volume, 0)
        XCTAssertNil(result.volumeChange)
        XCTAssertNil(result.target)
        XCTAssertTrue(result.records.isEmpty)
        XCTAssertThrowsError(try service.completion(data: TrainingData(), workout: workout, now: now))
    }
}
