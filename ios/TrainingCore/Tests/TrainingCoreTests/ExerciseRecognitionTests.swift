import Foundation
import Testing
@testable import TrainingCore

struct ExerciseRecognitionTests {
    private static func exercise(_ id: String, _ name: String) -> ExerciseDefinition { ExerciseDefinition(id: id, en: name, hy: name, unit: .reps) }
    private let upright = exercise("db_upright", "Dumbbell Upright Row"), squat = exercise("squat", "Squat"), tbar = exercise("tbar", "T-Bar Row")
    private let legCurl = exercise("leg_curl", "Lying Leg Curl"), stone = exercise("custom-stone", "Atlas Stone")

    private var recognition: ExerciseRecognition {
        let builtIn = [upright, squat, tbar, legCurl]
        let roles = ["db_upright": ["shoulders": 1.0], "squat": ["quads": 1.0], "tbar": ["upperBack": 1.0, "lats": 1.0], "leg_curl": ["hamstrings": 1.0]]
        return ExerciseRecognition(known: builtIn + [stone], builtIn: builtIn, profiles: roles.mapValues { ExerciseProfile(roles: $0, frames: ["a", "b"]) }, aliases: [:])
    }

    @Test(arguments: [("Kettlebell Upright Row", "db_upright"), ("Zercher Squat", "squat"), ("Atlas Stone", nil), ("Lying Biceps Curl", nil), ("", nil)])
    func theClosestMovementHasPictures(name: String, id: String?) { #expect(recognition.closest(to: [name])?.id == id) }

    @Test func otherNamesAndMusclesFillTheShortlist() {
        #expect(recognition.shortlist(for: ["Meadows"], .init(otherNames: [], muscles: [])).isEmpty)
        #expect(recognition.shortlist(for: ["Meadows"], .init(otherNames: ["Landmine row"], muscles: ["lats", "upperBack"])).first == tbar)
        #expect(recognition.shortlist(for: ["Meadows"], .init(otherNames: [], muscles: ["lats", "upperBack"])) == [tbar])
    }

    @Test func theModelsNumbersAreChecked() {
        let list = [tbar, upright, stone]
        #expect(recognition.result(same: 1, closest: 1, in: list, for: ["Meadows"]) == .init(same: tbar, closest: tbar))
        #expect(recognition.result(same: 0, closest: 9, in: list, for: ["Meadows"]) == .init(same: nil, closest: nil))
        // Another implement is another exercise, and a name that agrees outweighs the model.
        #expect(recognition.result(same: 2, closest: 1, in: list, for: ["Kettlebell Upright Row"]) == .init(same: nil, closest: upright))
        // The user's own exercise can be the same, but has no pictures to lend.
        #expect(recognition.result(same: 3, closest: 3, in: list, for: ["Stone lift"]) == .init(same: stone, closest: nil))
    }

    @Test func theQuestionNumbersTheList() {
        let question = recognition.question(["Meadows"], .init(otherNames: ["Landmine row"], muscles: []), [tbar, stone])
        #expect(question == "Exercise: Meadows. Also called: Landmine row.\nList:\n1. T-Bar Row (lats, upperBack)\n2. Atlas Stone")
    }

    @Test func borrowedPicturesGiveWayToOwnOnes() throws {
        let library = ExerciseLibraryService(), known = ["squat": ExerciseProfile(roles: [:], frames: ["a", "b"])]
        let picture = ExerciseLibraryService.picturePrefix + "AAAA"
        var data = TrainingData()
        let borrowed = try library.record(name: "Zercher", armenian: "", unit: .reps, note: "", media: "", picturesOf: "squat")
        data.setRecord(borrowed, id: "custom-z", collection: "exercises")
        #expect(data.pictureSource(of: "custom-z") == "squat")
        #expect(data.ownProfiles(known: known)["custom-z"]?.frames == ["a", "b"])
        #expect(data.ownProfiles()["custom-z"] == nil)
        data.setRecord(try library.record(name: "Zercher", armenian: "", unit: .reps, note: "", media: "", pictures: [picture], original: borrowed), id: "custom-z", collection: "exercises")
        #expect(data.pictureSource(of: "custom-z") == nil)
        #expect(data.ownProfiles(known: known)["custom-z"]?.frames == [picture])
    }
}
