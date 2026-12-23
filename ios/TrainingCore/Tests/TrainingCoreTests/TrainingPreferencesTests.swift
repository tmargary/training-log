import Foundation
import Testing
@testable import TrainingCore

struct TrainingPreferencesTests {
    private let now = Date(timeIntervalSince1970: 1796126400)

    private func data(_ profile: [String: String]) -> TrainingData {
        TrainingData(collections: ["settings": .object(["nativeProfile": .object(profile.mapValues { .string($0) })])])
    }

    @Test func savingKeepsOtherAnswers() {
        var data = data(["goal": "Ուժ", "equipment": "gym", "days": "3", "start": "2026-12-01"])
        var preferences = data.trainingPreferences
        preferences.days = 4
        data.setTrainingPreferences(preferences)
        let profile = data.records("settings")["nativeProfile"]
        #expect(profile?["goal"] == .string("Ուժ"))
        #expect(profile?["days"] == .string("4"))
        #expect(data.trainingPreferences == preferences)
    }

    @Test func typedPrioritiesAreRecognizedAndOtherWordsKept() {
        var data = data(["priorities": "Կուրծք, better posture"])
        var preferences = data.trainingPreferences
        #expect(preferences.priorities == [.chest])
        preferences.toggle(.chest)
        preferences.toggle(.calves)
        #expect(preferences.priorities == [.calves])
        data.setTrainingPreferences(preferences)
        #expect(data.records("settings")["nativeProfile"]?["priorities"] == .string("better posture, calves"))
    }

    @Test func exclusionsAreAddedOnceAndRemoved() {
        var preferences = data(["disliked": "Back Squat; Leg Press"]).trainingPreferences
        #expect(preferences.excluded == ["Back Squat", "Leg Press"])
        preferences.exclude("Leg Press")
        preferences.include("Back Squat")
        #expect(preferences.excluded == ["Leg Press"])
    }

    /// Every offered choice must be text the shared planner understands.
    @Test(arguments: TrainingPreferences.Equipment.allCases)
    func plannerRespectsEquipment(_ equipment: TrainingPreferences.Equipment) throws {
        var data = TrainingData()
        data.setTrainingPreferences(TrainingPreferences(equipment: equipment.rawValue, start: now))
        let items = try SharedWorkoutPlanner().plan(data: data, checkIn: WorkoutCheckIn(minutes: 60), now: now).items
        #expect(!items.isEmpty)
        let machines: Set = ["leg_press", "lat_pd", "machine_press", "machine_row", "seated_row", "leg_curl", "cs_row"]
        if equipment != .gym { #expect(items.allSatisfy { !machines.contains($0.id) || ($0.id == "cs_row" && equipment == .dumbbellsAndBench) }) }
        if equipment == .bodyweight { #expect(items.allSatisfy { $0.load == nil }) }
    }

    @Test func plannerLeavesOutExcludedExercises() throws {
        var data = TrainingData(), preferences = TrainingPreferences(start: now)
        data.setTrainingPreferences(preferences)
        let planner = SharedWorkoutPlanner(), checkIn = WorkoutCheckIn(minutes: 60)
        let first = try #require(try planner.plan(data: data, checkIn: checkIn, now: now).items.first)
        let catalog = try JSONDecoder().decode([ExerciseDefinition].self, from: Data(contentsOf: URL(filePath: #filePath)
            .deletingLastPathComponent().appending(path: "../../../App/Resources/ExerciseCatalog.json")))
        preferences.exclude(try #require(catalog.first { $0.id == first.id }).en)
        data.setTrainingPreferences(preferences)
        #expect(try !planner.plan(data: data, checkIn: checkIn, now: now).items.contains { $0.id == first.id })
    }
}
