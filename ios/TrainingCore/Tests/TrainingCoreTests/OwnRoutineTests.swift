import Foundation
import Testing
@testable import TrainingCore

struct OwnRoutineTests {
    private let now = Date(timeIntervalSince1970: 1_798_459_200)
    private let bench = PlannedDay.Exercise(id: "bench", sets: 3, low: 8, high: 12, rir: 2, rest: 120)
    private let squat = PlannedDay.Exercise(id: "squat", sets: 4, low: 5, high: 8, rir: 2, rest: 150)
    private func routine(_ name: String, _ exercises: [PlannedDay.Exercise], at seconds: Double = 0) -> OwnRoutine {
        OwnRoutine(name: name, groups: [.chest], minutes: 45, exercises: exercises, created: Date(timeIntervalSince1970: seconds))
    }

    @Test func routinesSurviveABackupNewestFirst() throws {
        var data = TrainingData()
        try data.setRoutine(routine(" Push ", [bench], at: 1)); try data.setRoutine(routine("Legs", [squat], at: 2))
        let restored = try BackupService().preview(BackupService().exportWeb(data), existing: TrainingData(), catalog: []).after
        #expect(restored.ownRoutines == data.ownRoutines)
        #expect(restored.ownRoutines.map(\.name) == ["Legs", "Push"])
        data.removeRoutine(data.ownRoutines[0].id)
        #expect(data.ownRoutines.map(\.name) == ["Push"])
        #expect(throws: (any Error).self) { try data.setRoutine(routine("  ", [bench])) }
        #expect(throws: (any Error).self) { try data.setRoutine(routine("Empty", [])) }
    }

    @Test func routinesGetTheirWeightsAndReplacements() throws {
        var data = TrainingData()
        try data.setRoutine(routine("Mixed", [bench, squat, .init(id: "gone", sets: 1, low: 8, high: 8, rir: nil, rest: 60)], at: 1))
        try data.setRoutine(routine("Legs", [squat], at: 2))
        let all = WorkoutRoutine.own(in: data, known: ["bench", "squat", "db_bench"], now: now)
        #expect(all.map { $0.plan.items.map(\.id) } == [["squat"], ["bench", "squat"]])
        #expect(all.allSatisfy { $0.isOwn })
        #expect(all[1].plan.items[1].sets == 4 && all[1].plan.items[1].amounts?.count == 4)
        data.replaceAlways("bench", with: "db_bench")
        #expect(WorkoutRoutine.own(in: data, known: ["bench", "squat", "db_bench"], now: now)[1].plan.items[0].id == "db_bench")
    }

    @Test func mergedExercisesChangeInRoutinesAndPlannedDays() throws {
        var data = TrainingData()
        let own = PlannedDay.Exercise(id: "custom-1", sets: 2, low: 8, high: 12, rir: 2, rest: 90), day = MetricService.day(Date())
        try data.setRoutine(routine("Push", [own, bench]))
        try data.setPlannedDay(PlannedDay(day: day, minutes: 45, exercises: [own]))
        try data.renameKept("custom-1", to: "bench")
        #expect(data.ownRoutines[0].exercises.map(\.id) == ["bench"])
        #expect(data.plannedDay(on: day)?.exercises.map(\.id) == ["bench"])
    }

    @Test func aRoutineIsChosenApartFromTheLastDays() throws {
        let definition = ExerciseDefinition(id: "bench", en: "Bench", hy: "Bench", unit: .reps)
        var workout = WorkoutSession(startedAt: now.addingTimeInterval(-86_400))
        workout.exercises = [WorkoutExercise(definition: definition, sets: (0..<4).map { _ in WorkoutSet(weight: 60, amount: 8, rir: 0, loggedAt: workout.startedAt) })]
        try workout.finish(at: workout.startedAt.addingTimeInterval(1800))
        let outline = PlannedDay(day: MetricService.day(now), minutes: 45), planner = WeekPlanner()
        let rested = try planner.request(for: outline, isRoutine: true, data: TrainingData(), exercises: [:], now: now)
        let trained = try planner.request(for: outline, isRoutine: true, data: TrainingData(workouts: [workout]), exercises: [:], now: now)
        #expect(trained.prompt == rested.prompt)
        #expect(trained.prompt.contains("a routine to repeat") && !trained.prompt.contains("Last 7 days"))
        let suggested = try planner.suggest(for: outline, isRoutine: true, data: TrainingData(workouts: [workout]), exercises: [:], now: now)
        #expect(suggested.map(\.id) == rested.exercises(picks: []).map(\.id))
    }

    @Test func anotherAIIsAskedForARoutine() throws {
        var data = TrainingData()
        try data.setRoutine(routine("Legs", [squat]))
        let text = SessionExchange.briefing(data: data, exercises: [], for: .routine(routine("", [])), now: now) { _ in [] }
        #expect(text.contains("## Routine\n- Time: 45 minutes\n- Train: only chest"))
        #expect(text.contains("- Legs: squat 4 sets"))
        #expect(SessionExchange.parse(text) == nil, "The request itself holds no routine")
        #expect(SessionExchange.parse(#"{"amoor":1,"title":"Push","exercises":[{"name":"Bench","sets":3,"reps":8}]}"#)?.title == "Push")
    }
}
