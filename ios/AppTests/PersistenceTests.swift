import XCTest
import SwiftData
import TrainingCore
@testable import TrainingLog

@MainActor
final class PersistenceTests: XCTestCase {
    func testExistingStoreMigratesWithoutLosingWorkout() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("Legacy.store")
        let workout = WorkoutSession()
        try autoreleasepool {
            let schema = Schema([StoredWorkout.self])
            let config = ModelConfiguration("TrainingLog", schema: schema, url: url, cloudKitDatabase: .none)
            let container = try ModelContainer(for: schema, configurations: [config])
            let context = ModelContext(container)
            context.insert(StoredWorkout(id: workout.id, payload: try JSONEncoder().encode(workout)))
            try context.save()
        }
        let repository = try LocalWorkoutRepository(storageURL: url)
        XCTAssertEqual(try repository.loadData().workouts, [workout])
        var data = try repository.loadData()
        data.setRecord(.object(["kg": .number(75)]), id: "2026-12-22", collection: "weights")
        try repository.commit(data, replacing: repository.loadData(), isImport: false)
        XCTAssertEqual(try repository.loadData().workouts, [workout])
    }

    func testEveryChangeSurvivesReopeningTheStore() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("Reopen.store")
        func finished(daysAgo: Double) throws -> WorkoutSession {
            let start = Date(timeIntervalSince1970: 1_800_000_000 - daysAgo * 86_400)
            var workout = WorkoutSession(startedAt: start)
            try workout.addExercise(ExerciseDefinition(id: "bench", en: "Bench", hy: "Bench", unit: .reps), at: start)
            try workout.logSet(exerciseID: workout.exercises[0].id, setID: workout.exercises[0].sets[0].id, weightKg: 60, amount: 8, rir: 2, at: start)
            try workout.finish(at: start.addingTimeInterval(600))
            return workout
        }
        let repository = try LocalWorkoutRepository(storageURL: url)
        var data = TrainingData()
        data.workouts = [try finished(daysAgo: 1), try finished(daysAgo: 3), try finished(daysAgo: 2)]
        try repository.commit(data, replacing: repository.loadData())
        XCTAssertEqual(try LocalWorkoutRepository(storageURL: url).loadData(), try repository.loadData())

        data = try repository.loadData()
        let deleted = data.workouts.removeFirst()
        try data.workouts[0].updateNote("Edited")
        data.setRecord(.object(["kg": .number(75)]), id: "2026-12-22", collection: "weights")
        try repository.commit(data, replacing: repository.loadData())
        try repository.save(WorkoutSession())
        let reopened = try LocalWorkoutRepository(storageURL: url).loadData()
        XCTAssertEqual(reopened, try repository.loadData())
        XCTAssertEqual(reopened.workouts.count, 3)
        XCTAssertFalse(reopened.workouts.contains { $0.id == deleted.id })
        XCTAssertTrue(reopened.workouts.contains { $0.note == "Edited" })
    }

    func testImportCommitsCollectionsAndUndoTogether() throws {
        let repository = try LocalWorkoutRepository(inMemory: true)
        let before = try repository.loadData()
        var candidate = before
        candidate.workouts.append(WorkoutSession())
        candidate.setRecord(.object(["kg": .number(75)]), id: "2026-12-22", collection: "weights")
        try repository.commit(candidate, replacing: before, isImport: true)
        XCTAssertEqual(try repository.loadData(), candidate)
        XCTAssertEqual(try repository.undoImport(), before)
        XCTAssertEqual(try repository.loadData(), before)
    }

    func testFailedSaveRollsBackWorkoutsCollectionsAndCheckpoint() throws {
        enum Failure: Error { case simulatedDiskFailure }
        var fail = false
        let repository = try LocalWorkoutRepository(inMemory: true) { context in
            if fail { throw Failure.simulatedDiskFailure }
            try context.save()
        }
        try repository.save(WorkoutSession())
        let before = try repository.loadData()
        var candidate = before
        candidate.setRecord(.object(["kg": .number(75)]), id: "2026-12-22", collection: "weights")
        try candidate.workouts[0].addExercise(ExerciseDefinition(id: "bench", en: "Bench", hy: "Bench", unit: .reps))
        fail = true
        XCTAssertThrowsError(try repository.commit(candidate, replacing: before, isImport: true))
        XCTAssertEqual(try repository.loadData(), before)
        XCTAssertThrowsError(try repository.undoImport())
    }

    func testStalePreviewAndUndoCannotEraseLaterEdits() throws {
        let repository = try LocalWorkoutRepository(inMemory: true)
        let before = try repository.loadData()
        var imported = before
        imported.setRecord(.object(["kg": .number(75)]), id: "2026-12-22", collection: "weights")
        try repository.commit(imported, replacing: before, isImport: true)
        XCTAssertThrowsError(try repository.commit(before, replacing: before, isImport: true))
        var changed = imported
        changed.setRecord(.object(["kg": .number(76)]), id: "2026-12-23", collection: "weights")
        try repository.commit(changed, replacing: imported, isImport: false)
        XCTAssertThrowsError(try repository.undoImport())
        XCTAssertEqual(try repository.loadData(), changed)
    }
}
