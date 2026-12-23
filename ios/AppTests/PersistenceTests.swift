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

    func testLibraryExercisesHaveArmenianNamesAlsoInOldWorkouts() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".store")
        defer { try? FileManager.default.removeItem(at: url) }
        var workout = WorkoutSession()
        try workout.addExercise(ExerciseDefinition(id: "repdb-hang-clean", en: "Hang Clean", hy: "Hang Clean", unit: .reps))
        let old = try LocalWorkoutRepository(storageURL: url)
        try old.commit(TrainingData(workouts: [workout]), replacing: old.loadData(), isImport: false)

        let store = try WorkoutStore(repository: LocalWorkoutRepository(storageURL: url, armenianNames: WorkoutStore.libraryNames()), catalog: WorkoutStore.bundledCatalog())
        XCTAssertEqual(store.workouts.first?.exercises.first?.definition, store.exercise("repdb-hang-clean"))
        XCTAssertNotEqual(store.exercise("repdb-hang-clean")?.hy, "Hang Clean")
        XCTAssertTrue(store.builtInExercises.allSatisfy { $0.en != $0.hy })
        XCTAssertFalse(store.exercises(matching: ExerciseFilter(query: "կախում պտտաձողից"), .hy).isEmpty, "Armenian words find library exercises")
    }

    func testMatchedNamesAreMergedAndCanBeUndone() async throws {
        let file = Data("""
        {"app":"w26","version":1,"sessions":{"a":{"id":"a","status":"done","startedAt":1796112000000,"finishedAt":1796115600000,"exercises":[
          {"ex":"LAT PULL-DOWN","sets":[{"done":true,"w":50,"r":10,"at":1796113000000}]},
          {"ex":"Atlas Stone","sets":[{"done":true,"w":80,"r":3,"at":1796114000000}]}]}}}
        """.utf8)
        let store = try WorkoutStore(repository: LocalWorkoutRepository(inMemory: true), catalog: WorkoutStore.bundledCatalog())
        let model = ExerciseMatchingModel()
        let plan = try store.previewImport(file)
        await model.load(from: store, plan: plan)
        XCTAssertEqual(model.links.mapValues(\.target.id), ["LAT PULL-DOWN": "lat_pd"], "Only the known name is chosen in advance")
        XCTAssertEqual(model.items.count, 2)
        XCTAssertTrue(store.importData(try plan.merging(model.links)))
        XCTAssertEqual(store.workouts.first?.exercises.map(\.definition.id), ["lat_pd", "Atlas Stone"])
        XCTAssertEqual(try store.previewImport(file).addedWorkouts, 0, "The same file is recognised afterwards")

        await model.load(from: store)
        XCTAssertEqual(model.items.map(\.id), ["Atlas Stone"])
        let squat = try XCTUnwrap(store.exercise("goblet"))
        model.choose(squat, for: model.items[0].exercise)
        let before = store.data
        XCTAssertTrue(store.merge(model.links))
        XCTAssertEqual(store.workouts.first?.exercises.last?.definition, squat)
        XCTAssertFalse(store.isOwn("goblet"))
        store.undoImport()
        XCTAssertNil(store.errorMessage)
        XCTAssertEqual(store.data, before)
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
