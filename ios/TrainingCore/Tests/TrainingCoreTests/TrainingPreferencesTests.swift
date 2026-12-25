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

    @Test func oneChoiceSetsHowOftenAnExerciseIsSuggested() throws {
        let press = ExerciseDefinition(id: "leg_press", en: "Leg Press", hy: "Ոտքերի մամլիչ", unit: .reps)
        var data = data(["liked": "Leg Press", "disliked": "Back Squat"])
        #expect(data.suggestionFrequency(of: press) == .normal)
        try data.setSuggestionFrequency(.less, of: press)
        #expect(data.suggestionFrequency(of: press) == .less)
        #expect(data.trainingPreferences.favorites == ["Leg Press"])
        try data.setSuggestionFrequency(.never, of: press)
        #expect(data.suggestionFrequency(of: press) == .never)
        #expect(data.trainingPreferences.excluded == ["Back Squat", "Leg Press"])
        #expect(data.trainingPreferences.favorites.isEmpty)
        #expect(!data.exercisePreferences(for: "leg_press").suggestLess)
        try data.setSuggestionFrequency(.normal, of: press)
        #expect(data.suggestionFrequency(of: press) == .normal)
        #expect(data.trainingPreferences.excluded == ["Back Squat"])
    }

    @Test func anExerciseCanBeLeftOutBeforePreferencesAreSaved() throws {
        var data = TrainingData()
        let planner = SharedWorkoutPlanner(), checkIn = WorkoutCheckIn(minutes: 60)
        let usual = try planner.plan(data: data, checkIn: checkIn, now: now).items
        let first = try #require(usual.first)
        let catalog = try JSONDecoder().decode([ExerciseDefinition].self, from: Data(contentsOf: URL(filePath: #filePath)
            .deletingLastPathComponent().appending(path: "../../../App/Resources/ExerciseCatalog.json")))
        let exercise = try #require(catalog.first { $0.id == first.id })
        try data.setSuggestionFrequency(.never, of: exercise)
        #expect(data.suggestionFrequency(of: exercise) == .never)
        let plan = try planner.plan(data: data, checkIn: checkIn, now: now)
        #expect(!plan.items.isEmpty)
        #expect(!plan.items.contains { $0.id == first.id })
        #expect(plan.alternatives?.values.contains { $0.contains(first.id) } != true, "Nor is it offered as an exchange")

        // The list alone does not start a program.
        #expect(!data.hasTrainingPreferences)
        #expect(try SharedWorkoutRoutines().routines(data: data, now: now).isEmpty)
        #expect(try SharedTrainingDashboard().dashboard(data: data, now: now).program == nil)

        // Preferences saved later keep it.
        data.setTrainingPreferences(data.trainingPreferences)
        #expect(data.hasTrainingPreferences)
        #expect(data.trainingPreferences.excluded == [exercise.en])
        try data.setSuggestionFrequency(.normal, of: exercise)
        #expect(data.trainingPreferences.excluded.isEmpty)
    }

    @Test func allowingAnExerciseAgainRestoresTheSuggestion() throws {
        var data = TrainingData()
        let planner = SharedWorkoutPlanner(), checkIn = WorkoutCheckIn(minutes: 60)
        let press = ExerciseDefinition(id: "leg_press", en: "Leg Press", hy: "Ոտքերի մամլիչ", unit: .reps)
        let usual = try planner.plan(data: data, checkIn: checkIn, now: now).items.map(\.id)
        try data.setSuggestionFrequency(.never, of: press)
        try data.setSuggestionFrequency(.normal, of: press)
        #expect(data.suggestionFrequency(of: press) == .normal)
        #expect(try planner.plan(data: data, checkIn: checkIn, now: now).items.map(\.id) == usual)
    }

    @Test func favoritesAndExclusionsNeverOverlap() {
        var preferences = data(["liked": "Back Squat"]).trainingPreferences
        preferences.exclude("Back Squat")
        #expect(preferences.favorites.isEmpty)
        preferences.favor("Back Squat")
        #expect(preferences.excluded.isEmpty)
        #expect(preferences.favorites == ["Back Squat"])
    }

    @Test func typedWorkoutLengthIsRead() {
        #expect(data(["minutes": "75 րոպե"]).trainingPreferences.minutes == 75)
        #expect(data(["minutes": "about an hour"]).trainingPreferences.minutes == 60)
        #expect(data(["minutes": "9999"]).trainingPreferences.minutes == 60)
    }

    @Test func strengthGoalMeansFewerRepsAndLongerRestOnMainLifts() throws {
        var data = TrainingData(), preferences = TrainingPreferences(start: now)
        data.setTrainingPreferences(preferences)
        let planner = SharedWorkoutPlanner(), checkIn = WorkoutCheckIn(minutes: 60)
        let muscle = try planner.plan(data: data, checkIn: checkIn, now: now)
        #expect(muscle.items.allSatisfy { $0.low >= 8 })
        preferences.goal = .strength
        data.setTrainingPreferences(preferences)
        #expect(data.trainingPreferences.goal == .strength)
        let strength = try planner.plan(data: data, checkIn: checkIn, now: now)
        let main = strength.items.filter { $0.low == 5 }
        #expect(!main.isEmpty)
        #expect(main.allSatisfy { $0.high == 8 && $0.rest >= 180 })
        #expect(strength.items.contains { $0.low >= 8 })
        #expect(strength.minutes <= 60)
        #expect(try SharedWorkoutRoutines().routines(data: data, now: now).contains { $0.plan.items.contains { $0.low == 5 } })
    }

    @Test func favoriteExercisesAreSuggested() throws {
        var data = TrainingData()
        data.setTrainingPreferences(TrainingPreferences(start: now))
        let planner = SharedWorkoutPlanner(), checkIn = WorkoutCheckIn(minutes: 60)
        let usual = Set(try planner.plan(data: data, checkIn: checkIn, now: now).items.map(\.id))
        let favorites = ["bench": "Barbell Bench Press", "lat_pd": "Wide-Grip Lat Pulldown", "seated_row": "Seated Cable Row"].filter { !usual.contains($0.key) }
        #expect(!favorites.isEmpty)
        for (id, name) in favorites {
            var preferences = TrainingPreferences(start: now)
            preferences.favor(name)
            data.setTrainingPreferences(preferences)
            #expect(try planner.plan(data: data, checkIn: checkIn, now: now).items.contains { $0.id == id }, "\(name) is preferred")
            let sore = try planner.plan(data: data, checkIn: WorkoutCheckIn(minutes: 60, sore: ["chest", "lats", "upperBack"]), now: now)
            #expect(!sore.items.contains { $0.id == id }, "\(name) waits while its muscles are sore")
        }
    }

    @Test func workoutLengthShortensRoutines() throws {
        func longest(_ minutes: Int) throws -> Int {
            var data = TrainingData()
            data.setTrainingPreferences(TrainingPreferences(start: now, minutes: minutes))
            return try SharedWorkoutRoutines().routines(data: data, now: now).filter { ["A", "B", "C"].contains($0.id) }.map(\.plan.items.count).max() ?? 0
        }
        #expect(try longest(30) < longest(120))
    }

    @Test func programLengthReachesTheDashboard() throws {
        var data = TrainingData(), preferences = TrainingPreferences(start: now)
        preferences.duration = "8"
        data.setTrainingPreferences(preferences)
        #expect(try SharedTrainingDashboard().dashboard(data: data, now: now).program?.totalWeeks == 8)
    }

    /// The planner also reads exercise names in these older answers, so they must become visible before the text goes.
    @Test func deletingOldAnswersKeepsTheirExclusions() {
        var data = data(["equipment": "gym", "age": "30", "height": "178 սմ", "sex": "", "technique": "Back Squat, balance", "limits": "no single-leg press"])
        #expect(data.heightCm == 178)
        #expect(data.unusedAnswers == ["age": "30", "height": "178 սմ", "technique": "Back Squat, balance", "limits": "no single-leg press"])
        data.deleteUnusedAnswers(exerciseNames: ["Leg Press", "Single-Leg Press", "Back Squat"])
        #expect(data.unusedAnswers.isEmpty)
        #expect(Set(data.trainingPreferences.excluded) == ["Back Squat", "Single-Leg Press"])
        #expect(data.trainingPreferences.equipment == "gym")
        #expect(data.heightCm == 178)
    }
}
