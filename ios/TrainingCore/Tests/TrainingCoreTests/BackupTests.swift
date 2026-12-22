import XCTest
@testable import TrainingCore

final class BackupTests: XCTestCase {
    let catalog = [ExerciseDefinition(id: "bench", en: "Bench", hy: "Մամլում", unit: .reps), ExerciseDefinition(id: "plank", en: "Plank", hy: "Պլանկ", unit: .s)]
    let source = Data(#"{"app":"w26","version":1,"settings":{"heightCm":175,"futureSetting":{"enabled":true}},"weights":{"2026-12-01":{"date":"2026-12-01","kg":75.125}},"sessions":{"csv-original-id":{"id":"csv-original-id","date":"2026-12-01","status":"done","startedAt":1796126400123,"finishedAt":1796130000123,"note":"Keep this note","exercises":[{"ex":"bench","sessionNote":"Keep exercise notes","sets":[{"done":true,"w":25.125,"r":8,"rir":2,"at":1796126500456,"source":{"original":"untouched"}},{"done":false,"w":"","r":"","rir":""}]},{"ex":"plank","sets":[{"done":true,"seconds":45,"rir":null}]}]}},"futureCollection":{"record":{"value":123456789012345678.12345}}}"#.utf8)

    func testWebAndNativeRoundTripsPreserveHistoricalFieldsAndSourceBytes() throws {
        let service = BackupService()
        let plan = try service.preview(source, existing: TrainingData(), catalog: catalog)
        XCTAssertEqual(plan.addedWorkouts, 1)
        XCTAssertEqual(plan.after.sourceFiles, [source])
        let workout = try XCTUnwrap(plan.after.workouts.first)
        XCTAssertEqual(workout.loggedSets, 2)
        XCTAssertEqual(workout.totalSets, 3)
        XCTAssertEqual(workout.exercises[0].sets[0].weightKg, 25.125)
        XCTAssertEqual(workout.exercises[0].sets[0].loggedAt?.timeIntervalSince1970 ?? 0, 1796126500.456, accuracy: 0.000001)
        XCTAssertEqual(workout.exercises[1].sets[0].amount, 45)
        let exported = try JSONDecoder().decode(JSONValue.self, from: service.exportWeb(plan.after))
        let original = try JSONDecoder().decode(JSONValue.self, from: source)
        for key in ["sessions", "settings", "weights", "futureCollection"] { XCTAssertEqual(exported[key], original[key]) }
        let native = try service.export(plan.after)
        let restored = try service.preview(native, existing: TrainingData(), catalog: catalog)
        XCTAssertEqual(restored.after, plan.after)
    }

    func testRepeatedImportSkipsDuplicatesAndChangedSourceConflicts() throws {
        let service = BackupService()
        let first = try service.preview(source, existing: TrainingData(), catalog: catalog).after
        let repeatPlan = try service.preview(source, existing: first, catalog: catalog)
        XCTAssertEqual(repeatPlan.addedWorkouts, 0)
        XCTAssertEqual(repeatPlan.skippedWorkouts, 1)
        XCTAssertEqual(repeatPlan.after, first)
        let altered = Data(String(decoding: source, as: UTF8.self).replacingOccurrences(of: "25.125", with: "26.125").utf8)
        XCTAssertThrowsError(try service.preview(altered, existing: first, catalog: catalog))
        XCTAssertEqual(first.workouts[0].exercises[0].sets[0].weightKg, 25.125)
    }

    func testImportCannotOverwriteNativeEdits() throws {
        let service = BackupService()
        var data = try service.preview(source, existing: TrainingData(), catalog: catalog).after
        let exercise = data.workouts[0].exercises[0]
        try data.workouts[0].editSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: 30, amount: 9, rir: 1)
        XCTAssertThrowsError(try service.preview(source, existing: data, catalog: catalog))
        let exported = try JSONDecoder().decode(JSONValue.self, from: service.exportWeb(data))
        let row = try XCTUnwrap(exported["sessions"]["csv-original-id"]["exercises"].array?.first)
        XCTAssertEqual(row["sessionNote"].string, "Keep exercise notes")
        XCTAssertEqual(row["sets"].array?.first?["w"].number, 30)
        XCTAssertEqual(row["sets"].array?.first?["source"]["original"].string, "untouched")
    }

    func testInvalidBatchIsRejectedBeforeMutation() throws {
        let service = BackupService()
        let existing = TrainingData(workouts: [WorkoutSession()])
        let invalid = Data(String(decoding: source, as: UTF8.self).replacingOccurrences(of: "\"r\":8", with: "\"r\":\"bad\"").utf8)
        XCTAssertThrowsError(try service.preview(invalid, existing: existing, catalog: catalog))
        XCTAssertEqual(existing.workouts.count, 1)
        XCTAssertThrowsError(try service.preview(Data(#"{"app":"w26","version":2}"#.utf8), existing: existing, catalog: catalog))
        let twoActive = Data(#"{"app":"w26","version":1,"sessions":{"a":{"id":"a","date":"2026-12-01","status":"active","exercises":[]}}}"#.utf8)
        XCTAssertThrowsError(try service.preview(twoActive, existing: existing, catalog: catalog))
    }

    func testAuxiliaryConflictsAreNotOverwritten() throws {
        let existing = TrainingData(collections: ["settings": .object(["heightCm": .number(180)])])
        XCTAssertThrowsError(try BackupService().preview(source, existing: existing, catalog: catalog))
        XCTAssertEqual(existing.records("settings")["heightCm"], .number(180))
    }

    func testRollbackRestoresAllCollectionsAndRefusesToEraseLaterChanges() throws {
        let before = TrainingData()
        let after = try BackupService().preview(source, existing: before, catalog: catalog).after
        let checkpoint = ImportCheckpoint(before: before, after: after)
        XCTAssertEqual(try checkpoint.restored(replacing: after), before)
        var changed = after
        changed.setRecord(.object(["kg": .number(76)]), id: "2026-12-02", collection: "weights")
        XCTAssertThrowsError(try checkpoint.restored(replacing: changed))
        XCTAssertEqual(changed.records("weights").count, 2)
    }

    func testRemovedSetDoesNotInheritAnotherSetsSourceMetadata() throws {
        var data = try BackupService().preview(source, existing: TrainingData(), catalog: catalog).after
        let e = data.workouts[0].exercises[0]
        try data.workouts[0].removeSet(exerciseID: e.id, setID: e.sets[0].id)
        let web = try JSONDecoder().decode(JSONValue.self, from: BackupService().exportWeb(data))
        let set = web["sessions"]["csv-original-id"]["exercises"].array?[0]["sets"].array?[0]
        XCTAssertEqual(set?["done"], .bool(false))
        XCTAssertEqual(set?["source"], .null)
    }

    func testCustomDistanceUnitsSurviveWebImportAndNativeEdits() throws {
        let bytes = Data(#"{"app":"w26","version":1,"exercises":{"custom-carry":{"name":"My carry","unit":"m"}},"sessions":{"a":{"id":"a","status":"done","date":"2026-12-01","exercises":[{"ex":"custom-carry","sets":[{"done":true,"w":20,"r":30.5}]}]}}}"#.utf8)
        let service = BackupService()
        var data = try service.preview(bytes, existing: TrainingData(), catalog: []).after
        let exercise = data.workouts[0].exercises[0]
        XCTAssertEqual(exercise.definition.unit, .m)
        try data.workouts[0].editSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: 20, amount: 35.5, rir: nil)
        let roundTrip = try service.preview(service.exportWeb(data), existing: TrainingData(), catalog: []).after
        XCTAssertEqual(roundTrip.workouts[0].exercises[0].definition.unit, .m)
        XCTAssertEqual(roundTrip.workouts[0].exercises[0].sets[0].amount, 35.5)
    }

    func testNotesCanBeEditedAndClearedWithoutLosingSourceMetadata() throws {
        let service = BackupService()
        var data = try service.preview(source, existing: TrainingData(), catalog: catalog).after
        XCTAssertEqual(data.workouts[0].note, "Keep this note")
        XCTAssertEqual(data.workouts[0].exercises[0].note, "Keep exercise notes")
        try data.workouts[0].updateNote("")
        try data.workouts[0].updateNote("New note", exerciseID: data.workouts[0].exercises[0].id)
        let web = try JSONDecoder().decode(JSONValue.self, from: service.exportWeb(data))
        let workout = web["sessions"]["csv-original-id"]
        XCTAssertEqual(workout["note"], .string(""))
        XCTAssertEqual(workout["exercises"].array?.first?["sessionNote"], .string("New note"))
        XCTAssertEqual(data.sourceFiles, [source])
    }
}

final class ProgressTests: XCTestCase {
    func testRetiredNutritionDataSurvivesImportAndBothExportFormats() throws {
        let source = Data(#"{"app":"w26","version":1,"sessions":{},"settings":{"nutritionTargets":{"kcal":2300,"unknown":"keep"},"nutritionChanges":[{"date":"2026-12-01","targets":{"proteinG":150}}],"nutritionDisplay":"hand","events":[{"type":"sick","date":"2026-12-01"}],"programReview":{"decision":"keep"}}}"#.utf8)
        let service = BackupService()
        let imported = try service.preview(source, existing: TrainingData(), catalog: []).after
        let expected = try JSONDecoder().decode(JSONValue.self, from: source)["settings"]
        let web = try JSONDecoder().decode(JSONValue.self, from: service.exportWeb(imported))
        XCTAssertEqual(web["settings"], expected)
        let native = try service.export(imported)
        let restored = try service.preview(native, existing: TrainingData(), catalog: []).after
        XCTAssertEqual(restored.collections["settings"], expected)
    }
    func testMeasurementEditRetainsUnknownFieldsAndRejectsInvalidNumbers() throws {
        let service = MetricService()
        let original = JSONValue.object(["source": .string("scale"), "kg": .number(80)])
        let edited = try service.record(kind: .weights, date: "2026-12-01", values: ["kg": "75,5"], original: original)
        XCTAssertEqual(edited["source"], .string("scale"))
        XCTAssertEqual(edited["kg"].number, 75.5)
        for value in ["nan", "inf", "-1", "", "abc"] {
            XCTAssertThrowsError(try service.record(kind: .weights, date: "2026-12-01", values: ["kg": value]))
        }
    }
    func testExerciseMetadataRejectsUnsafeMediaAndKeepsStableFields() throws {
        let service = ExerciseLibraryService()
        XCTAssertThrowsError(try service.record(name: "Bench", armenian: "", unit: .reps, note: "", media: "javascript:alert(1)"))
        let record = try service.record(name: "Bench", armenian: "", unit: .reps, note: "", media: "https://example.com/video", original: .object(["sourceID": .string("original")]))
        XCTAssertEqual(record["sourceID"], .string("original"))
    }
}
