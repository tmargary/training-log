import Foundation
import Testing
@testable import TrainingCore

/// Features the web app had before the iPhone app.
struct WebFeatureTests {
    private let now = Date(timeIntervalSince1970: 1796126400)
    private let press = ExerciseDefinition(id: "bench", en: "Barbell Bench Press", hy: "Ձողով մամլում պառկած", unit: .reps)
    private let row = ExerciseDefinition(id: "seated_row", en: "Seated Cable Row", hy: "Թիավարում", unit: .reps)
    private let fly = ExerciseDefinition(id: "cable_fly", en: "Cable Fly", hy: "Թռիչք", unit: .reps)
    private static let resources = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../App/Resources")

    private func workout(_ exercises: ExerciseDefinition..., sets: Int = 3) throws -> WorkoutSession {
        var workout = WorkoutSession(startedAt: now)
        for exercise in exercises {
            try workout.addExercise(exercise, at: now)
            for _ in 1..<sets { try workout.addSet(to: workout.exercises.last!.id, at: now) }
        }
        return workout
    }

    private func log(_ workout: inout WorkoutSession, _ exercise: Int, _ set: Int, kg: Double = 40, reps: Double = 8, after seconds: Double = 0) throws {
        let target = workout.exercises[exercise]
        try workout.logSet(exerciseID: target.id, setID: target.sets[set].id, weightKg: kg, amount: reps, rir: 2, at: now.addingTimeInterval(seconds))
    }

    @Test func replacingAfterSomeSetsKeepsThem() throws {
        var workout = try workout(press, row)
        try log(&workout, 0, 0)
        let id = try workout.replaceExercise(workout.exercises[0].id, with: fly)
        #expect(workout.exercises.map(\.definition.id) == ["bench", "cable_fly", "seated_row"])
        #expect(workout.exercises[0].sets.count == 1)
        #expect(workout.exercises[1].id == id)
        #expect(workout.exercises[1].sets.count == 2)
        #expect(workout.loggedSets == 1)
    }

    @Test func replacingInASupersetWithLoggedSetsKeepsTheSuperset() throws {
        var workout = try workout(press, row)
        try workout.groupWithNext(workout.exercises[0].id)
        try log(&workout, 0, 0)
        try workout.replaceExercise(workout.exercises[0].id, with: fly)
        #expect(workout.exercises.map(\.definition.id) == ["bench", "seated_row", "cable_fly"])
        #expect(workout.exercises[0].groupID == workout.exercises[1].groupID)
        #expect(workout.exercises[2].groupID == nil)
    }

    @Test func chosenRestIsUsedSharedAndExported() throws {
        var workout = try workout(press, row)
        try workout.groupWithNext(workout.exercises[0].id)
        try workout.setRest(150, for: workout.exercises[1].id)
        #expect(workout.exercises.map(\.restSeconds) == [150, 150])
        #expect(throws: DataError.self) { try workout.setRest(5, for: workout.exercises[0].id) }
        try log(&workout, 0, 0)
        #expect(WorkoutLogging().rest(after: workout.exercises[0].sets[0].id, in: workout) == 20)
        try log(&workout, 1, 0, after: 1)
        #expect(WorkoutLogging().rest(after: workout.exercises[1].sets[0].id, in: workout) == 150)
        let imported = try BackupService().preview(BackupService().exportWeb(TrainingData(workouts: [workout])), existing: TrainingData(), catalog: [press, row]).after.workouts[0]
        #expect(imported.exercises[0].restSeconds == 150)
    }

    @Test func aRoundHoldsTheWaitingSetsOfASuperset() throws {
        var workout = try workout(press, row)
        let logging = WorkoutLogging()
        #expect(logging.openRound(from: workout.exercises[0].sets[0].id, in: workout).count == 1)
        try workout.groupWithNext(workout.exercises[0].id)
        #expect(logging.openRound(from: workout.exercises[0].sets[1].id, in: workout).map(\.exerciseID) == workout.exercises.map(\.id))
        try log(&workout, 0, 1)
        #expect(logging.openRound(from: workout.exercises[1].sets[1].id, in: workout).count == 1)
    }

    @Test func combinedEditsAreOneRevision() throws {
        var workout = try workout(press, row)
        let before = workout
        try workout.combine { try $0.removeExercise($0.exercises[0].id); try $0.arrangeExercises($0.exercises.map(\.id)) }
        #expect(workout.revision == before.revision + 1)
        #expect(throws: WorkoutError.self) { try workout.combine { try $0.removeExercise($0.exercises[0].id); try $0.removeExercise(UUID()) } }
        #expect(workout.exercises.count == 1)
    }

    @Test func anExerciseMovesToThePlaceOfAnother() throws {
        var workout = try workout(press, row, fly)
        let ids = workout.exercises.map(\.id)
        try workout.moveExercise(ids[0], to: ids[2])
        #expect(workout.exercises.map(\.id) == [ids[1], ids[2], ids[0]])
        try workout.moveExercise(ids[0], to: ids[1])
        #expect(workout.exercises.map(\.id) == ids)
        #expect(throws: WorkoutError.self) { try workout.moveExercise(UUID(), to: ids[1]) }
        #expect(workout.exercises.map(\.id) == ids)
    }

    @Test func arrangingSplitsSeparatedSupersets() throws {
        var workout = try workout(press, row, fly)
        try workout.groupWithNext(workout.exercises[0].id)
        let ids = workout.exercises.map(\.id)
        try workout.arrangeExercises([ids[2], ids[0], ids[1]])
        #expect(workout.exercises[1].groupID != nil)
        try workout.arrangeExercises([ids[0], ids[2], ids[1]])
        #expect(workout.exercises.allSatisfy { $0.groupID == nil })
        #expect(throws: WorkoutError.self) { try workout.arrangeExercises([ids[0]]) }
    }

    @Test func aRecordBeatsEveryEarlierSession() throws {
        var earlier = try workout(press, sets: 1)
        try log(&earlier, 0, 0, kg: 60)
        try earlier.finish(at: now)
        let history = ExerciseHistory().sessions(of: press, in: [earlier]), logging = WorkoutLogging()
        var current = try workout(press, sets: 1)
        try log(&current, 0, 0, kg: 60)
        #expect(logging.record(of: current.exercises[0], earlier: history) == nil)
        try log(&current, 0, 0, kg: 62.5)
        #expect(logging.record(of: current.exercises[0], earlier: history).map { abs($0.now - 62.5 * (1 + 10 / 30.0)) < 0.001 } == true)
        #expect(logging.record(of: current.exercises[0], earlier: []) == nil)
        let record = try #require(logging.record(of: current.exercises[0], earlier: history))
        #expect(current.exercises[0].sets.first { $0.id == record.setID }?.weightKg == 62.5, "The set that reached it is known")
        #expect(record.previous < record.now)
    }

    @Test func suggestedExercisesCanBeExchanged() throws {
        var data = TrainingData()
        data.setTrainingPreferences(TrainingPreferences(start: now))
        let planner = SharedWorkoutPlanner()
        let plan = try planner.plan(data: data, checkIn: WorkoutCheckIn(), now: now)
        let (id, options) = try #require(plan.alternatives?.first { !$0.value.isEmpty })
        #expect(Set(options).isDisjoint(with: plan.items.map(\.id)))
        let changed = try planner.plan(data: data, checkIn: WorkoutCheckIn(swaps: [id: options[0]]), now: now)
        #expect(changed.items.contains { $0.id == options[0] })
        #expect(!changed.items.contains { $0.id == id })
        #expect(changed.originals?[options[0]] == id)
        #expect(changed.minutes <= 60)
    }

    @Test func dumbbellsTodayWidenTheChoice() throws {
        var data = TrainingData()
        data.setTrainingPreferences(TrainingPreferences(equipment: TrainingPreferences.Equipment.bodyweight.rawValue, start: now))
        let planner = SharedWorkoutPlanner()
        let plan = try planner.plan(data: data, checkIn: WorkoutCheckIn(), now: now)
        #expect(plan.offersDumbbells == true)
        #expect(plan.items.allSatisfy { !$0.id.hasPrefix("db_") })
        let withDumbbells = try planner.plan(data: data, checkIn: WorkoutCheckIn(dumbbellsToday: true), now: now)
        #expect(withDumbbells.items.map(\.id) != plan.items.map(\.id))
    }

    @Test func permanentReplacementsChangeRoutines() throws {
        var data = TrainingData()
        data.setTrainingPreferences(TrainingPreferences(start: now))
        func exercises() throws -> Set<String> { Set(try SharedWorkoutRoutines().routines(data: data, now: now).flatMap(\.plan.items).map(\.id)) }
        #expect(try exercises().contains("lat_pd"))
        data.replaceAlways("lat_pd", with: "pull_up")
        #expect(data.replacements == ["lat_pd": "pull_up"])
        #expect(try !exercises().contains("lat_pd"))
        data.replaceAlways("pull_up", with: "neutral_pd")
        #expect(data.replacements == ["lat_pd": "neutral_pd"])
        data.replaceAlways("neutral_pd", with: "lat_pd")
        #expect(data.replacements.isEmpty)
        // Exercises beyond the planner's own work as well.
        data.replaceAlways("lat_pd", with: "repdb-archer-push-ups")
        #expect(try exercises().contains("repdb-archer-push-ups"))
    }

    @Test func fastWeightGainIsReported() throws {
        func gainsFast(perWeek: Double) throws -> Bool? {
            var data = TrainingData()
            data.setTrainingPreferences(TrainingPreferences(start: now.addingTimeInterval(-40 * 86_400)))
            for day in 0..<28 {
                let date = MetricService.day(now.addingTimeInterval(-Double(day) * 86_400))
                data.setRecord(.object(["date": .string(date), "kg": .numeric(80 - Double(day) * perWeek / 7)]), id: date, collection: "weights")
            }
            return try SharedWorkoutPlanner().plan(data: data, checkIn: WorkoutCheckIn(), now: now).gainsWeightFast
        }
        #expect(try gainsFast(perWeek: 0.7) == true)
        #expect(try gainsFast(perWeek: 0.1) == false)
    }

    @Test func theDaysOfTheWeekAddUpToTheCredits() throws {
        func dashboard(hoursAgo: Double...) throws -> TrainingDashboard {
            let workouts = try hoursAgo.map { hours in
                let start = now.addingTimeInterval(-hours * 3600)
                var workout = WorkoutSession(startedAt: start)
                try workout.addExercise(press, at: start)
                try workout.logSet(exerciseID: workout.exercises[0].id, setID: workout.exercises[0].sets[0].id, weightKg: 40, amount: 8, rir: 2, at: start)
                try workout.finish(at: start.addingTimeInterval(60))
                return workout
            }
            return try SharedTrainingDashboard().dashboard(data: TrainingData(workouts: workouts), now: now)
        }
        let two = try dashboard(hoursAgo: 1, 49)
        #expect(two.days.count == 7 && two.days.first == two.start && two.days.last == two.end)
        #expect(two.days.compactMap { two.daily[$0]?["chest"] } == [1, 1])
        // Part of the same weekday of last week can still be within 168 hours, and gets its own column.
        for hours in stride(from: 145.0, to: 168, by: 1) {
            let edge = try dashboard(hoursAgo: hours)
            #expect(edge.credits["chest"] == 1)
            #expect(edge.days.reduce(0) { $0 + (edge.daily[$1]?["chest"] ?? 0) } == 1)
        }
    }

    @Test func theLibraryIsSearchedByNameEquipmentAndMuscle() throws {
        let catalog = try JSONDecoder().decode([ExerciseDefinition].self, from: Data(contentsOf: Self.resources.appending(path: "ExerciseCatalog.json")))
        let library = try JSONDecoder().decode([LibraryExercise].self, from: Data(contentsOf: Self.resources.appending(path: "ExerciseLibrary.json")))
        var profiles = try JSONDecoder().decode([String: ExerciseProfile].self, from: Data(contentsOf: Self.resources.appending(path: "ExerciseProfiles.json")))
        #expect(library.count > 600)
        #expect(Set(library.map(\.id)).isDisjoint(with: catalog.map(\.id)))
        #expect(library.allSatisfy { $0.frames.allSatisfy { $0.hasPrefix("https://raw.githubusercontent.com/RepDB/") } })
        #expect(library.compactMap(\.twin).allSatisfy { twin in catalog.contains { $0.id == twin } })
        for exercise in library { profiles[exercise.id] = exercise.profile }
        let extras = library.filter { $0.twin == nil }.map(\.definition)
        func search(_ query: String, muscle: String? = nil) -> [ExerciseDefinition] {
            ExerciseFilter(query: query, muscles: muscle.map { [$0] } ?? []).apply(to: catalog, library: extras, profiles: profiles, language: .en)
        }
        #expect(search("").count == catalog.count)
        #expect(search("kettlebell").contains { $0.id.hasPrefix("repdb-") })
        // The app's own exercise is found once. The one that was added to the library stays known for workouts logged with it.
        #expect(search("kettlebell upright row").map(\.id) == ["kettlebell_upright_row"])
        #expect(library.first { $0.id == "repdb-kettlebell-upright-row" }?.twin == "kettlebell_upright_row")
        #expect(profiles["repdb-kettlebell-upright-row"]?.roles == ["shoulders": 1, "upperBack": 1, "biceps": 0.5])
        #expect(profiles["repdb-kettlebell-upright-row"]?.frames.count == 2)
        #expect(search("db bench").contains { $0.id == "flat_db" })
        #expect(search("Կուրծք").contains { $0.id == "bench" })
        #expect(search("", muscle: "calves").allSatisfy { profiles[$0.id]?.roles["calves"] != nil })
        // Exercises from the library count towards muscles like the others.
        let press = try #require(extras.first { profiles[$0.id]?.roles["chest"] == 1 && $0.unit == .reps })
        var workout = try workout(press, sets: 1)
        try log(&workout, 0, 0)
        try workout.finish(at: now)
        #expect(try SharedTrainingDashboard().dashboard(data: TrainingData(workouts: [workout]), now: now).credits["chest"] == 1)
    }
}
