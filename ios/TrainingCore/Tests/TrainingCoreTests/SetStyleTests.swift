import Foundation
import Testing
@testable import TrainingCore

struct SetStyleTests {
    private let now = Date(timeIntervalSince1970: 1796126400)
    private let press = ExerciseDefinition(id: "leg_press", en: "Leg Press", hy: "Ոտքերով մամլում", unit: .reps)
    private let logging = WorkoutLogging()

    private typealias Entry = (style: SetStyle, kg: Double, reps: Double)

    private func workout(daysAgo: Double, _ sets: [Entry], waiting: Int = 0) throws -> WorkoutSession {
        let start = now.addingTimeInterval(-daysAgo * 86_400)
        var workout = WorkoutSession(startedAt: start)
        try workout.addExercise(press, at: start)
        for _ in 1..<(sets.count + waiting) { try workout.addSet(to: workout.exercises[0].id, at: start) }
        for (index, set) in sets.enumerated() {
            try workout.logSet(exerciseID: workout.exercises[0].id, setID: workout.exercises[0].sets[index].id, weightKg: set.kg, amount: set.reps, rir: 2,
                               style: set.style, at: start.addingTimeInterval(Double(index)))
        }
        if waiting == 0 { try workout.finish(at: start.addingTimeInterval(100)) }
        return workout
    }

    /// Style, weight and repetitions offered for a waiting set, as the app asks for them.
    private func offered(_ workout: WorkoutSession, _ index: Int, after past: [WorkoutSession]) -> (SetStyle, WorkoutLogging.Entry) {
        let exercise = workout.exercises[0], earlier = logging.earlierSessions(of: exercise, in: workout, history: past)
        let style = logging.style(for: exercise, index: index, previous: earlier.first?.sets ?? [])
        return (style, logging.entry(for: exercise, index: index, previous: ExerciseHistory.sessions(earlier, of: style).first?.sets ?? [], style: style))
    }

    @Test func theStyleSurvivesABackupAndEditing() throws {
        var workout = try workout(daysAgo: 1, [(.wide, 50, 12), (.standard, 60, 10)])
        let id = workout.exercises[0].id, set = workout.exercises[0].sets[0].id
        let read = try BackupService().preview(BackupService().exportWeb(TrainingData(workouts: [workout])), existing: TrainingData(), catalog: [press]).after.workouts[0]
        #expect(read.exercises[0].sets.map(\.style) == [.wide, .standard])
        try workout.editSet(exerciseID: id, setID: set, weightKg: 52.5, amount: 12, rir: nil)
        #expect(workout.exercises[0].sets[0].style == .wide)
        try workout.duplicateSet(exerciseID: id, setID: set)
        #expect(workout.exercises[0].sets[1].style == .wide)
        try workout.editSet(exerciseID: id, setID: set, weightKg: 52.5, amount: 12, rir: nil, style: .standard)
        #expect(workout.exercises[0].sets[0].style == .standard)
        #expect(workout.exercises[0].sets[0].webRecord == nil)
    }

    @Test func alternatingStylesAreOfferedAgain() throws {
        let past = try workout(daysAgo: 7, [(.wide, 50, 12), (.narrow, 40, 10), (.wide, 55, 11), (.narrow, 45, 9)])
        let today = try workout(daysAgo: 0, [(.wide, 52.5, 12)], waiting: 3)
        let second = offered(today, 1, after: [past])
        #expect(second.0 == .narrow)
        #expect(second.1.weight == 40)
        #expect(second.1.amount == 10)
        #expect(offered(today, 2, after: [past]).0 == .wide)
    }

    @Test func leavingThePatternKeepsTheNewStyle() throws {
        let past = try workout(daysAgo: 7, [(.standard, 100, 10), (.standard, 100, 10)])
        let today = try workout(daysAgo: 0, [(.wide, 80, 12)], waiting: 1)
        let next = offered(today, 1, after: [past])
        #expect(next.0 == .wide)
        #expect(next.1.weight == 80)
    }

    @Test func oneLegDoesNotStartWithTheWeightOfTwo() throws {
        let today = try workout(daysAgo: 0, [(.standard, 120, 10)], waiting: 1)
        #expect(logging.entry(for: today.exercises[0], index: 1, previous: [], style: .single).weight == nil)
        #expect(logging.entry(for: today.exercises[0], index: 1, previous: [], style: .wide).weight == 120)
    }

    @Test func theWeightOfTheLastSetIsKeptOverThePlan() throws {
        let plan = try JSONDecoder().decode(PlannedExercise.self, from: Data(#"{"id":"leg_press","sets":3,"low":10,"high":12,"rir":3,"rest":90,"load":60,"amount":10,"amounts":[12,11,10],"reason":"steady"}"#.utf8))
        var today = WorkoutSession(startedAt: now)
        try today.addExercise(press, prescription: plan, at: now)
        let id = today.exercises[0].id
        while today.exercises[0].sets.count < 3 { try today.addSet(to: id, at: now) }
        #expect(logging.entry(for: today.exercises[0], index: 1, previous: []).weight == 60)
        try today.logSet(exerciseID: id, setID: today.exercises[0].sets[0].id, weightKg: 65, amount: 12, rir: nil, at: now)
        let next = logging.entry(for: today.exercises[0], index: 1, previous: [])
        #expect(next.weight == 65)
        #expect(next.amount == 11)
    }

    @Test(arguments: [50, 70] as [Double]) func aChangedWeightReachesTheSetsAfterIt(weight: Double) throws {
        var today = try workout(daysAgo: 0, [(.standard, 60, 10), (.standard, 60, 10)], waiting: 1)
        let id = today.exercises[0].id, sets = today.exercises[0].sets.map(\.id)
        // Typed, but not logged yet.
        try today.undoSet(exerciseID: id, setID: sets[0], at: now)
        try today.undoSet(exerciseID: id, setID: sets[1], at: now)
        let typed = [sets[0]: weight]
        #expect(logging.entry(for: today.exercises[0], index: 0, previous: [], typed: typed).weight == 60)
        #expect((1...2).map { logging.entry(for: today.exercises[0], index: $0, previous: [], typed: typed).weight } == [weight, weight])
        #expect(logging.entry(for: today.exercises[0], index: 1, previous: []).weight == 60, "A reopened set keeps its weight until one before it changes")
        try today.logSet(exerciseID: id, setID: sets[0], weightKg: weight, amount: 10, rir: nil, at: now)
        #expect((1...2).map { logging.entry(for: today.exercises[0], index: $0, previous: []).weight } == [weight, weight])
        // A correction of a logged set counts as well.
        try today.editSet(exerciseID: id, setID: sets[0], weightKg: 55, amount: 10, rir: nil, at: now)
        #expect((1...2).map { logging.entry(for: today.exercises[0], index: $0, previous: []).weight } == [55, 55])
    }

    @Test func recentExercisesAreThoseOfThreeMonths() throws {
        func workout(_ daysAgo: Double, _ ids: [String], logged: Bool = true) throws -> WorkoutSession {
            let start = now.addingTimeInterval(-daysAgo * 86_400)
            var workout = WorkoutSession(startedAt: start)
            for id in ids {
                try workout.addExercise(ExerciseDefinition(id: id, en: id, hy: id, unit: .reps), at: start)
                let exercise = try #require(workout.exercises.last)
                try workout.logSet(exerciseID: exercise.id, setID: exercise.sets[0].id, weightKg: 20, amount: 10, rir: nil, at: start)
            }
            // Planned, but never done.
            try workout.addExercise(press, at: start)
            try workout.finish(at: start.addingTimeInterval(100))
            return workout
        }
        let workouts = [try workout(120, ["old", "squat"]), try workout(60, ["squat", "row"]), try workout(5, ["flat bench", "row"])]
        #expect(ExerciseHistory(aliases: ["flat bench": "bench"]).recentExercises(in: workouts, now: now) == ["bench", "row", "squat"])
    }

    @Test func recordsCompareOneStyle() throws {
        let past = try workout(daysAgo: 7, [(.standard, 100, 10), (.single, 40, 10)])
        let today = try workout(daysAgo: 0, [(.single, 50, 10)])
        let earlier = ExerciseHistory().sessions(of: press, in: [past])
        #expect(logging.record(of: today.exercises[0], earlier: earlier).map { abs($0.now - 70) < 0.01 } == true)
        let first = try workout(daysAgo: 0, [(.wide, 150, 10)])
        #expect(logging.record(of: first.exercises[0], earlier: earlier) == nil, "The first wide sets have nothing to beat")
        let records = try SharedTrainingDashboard().completion(data: TrainingData(workouts: [past, today]), workout: today, now: now).records
        #expect(records.map(\.style) == [.single])
        #expect(records.first.map { abs($0.pct - 25) < 0.01 } == true)
    }

    @Test func plannedWeightsFollowTheLatestStyle() throws {
        var data = TrainingData(workouts: [try workout(daysAgo: 14, [(.standard, 200, 10), (.standard, 200, 10)]),
                                           try workout(daysAgo: 7, [(.single, 60, 10), (.single, 60, 10), (.standard, 200, 10)])])
        data.setTrainingPreferences(TrainingPreferences(start: now))
        let planned = try #require(try SharedWorkoutRoutines().routines(data: data, now: now).flatMap(\.plan.items).first { $0.id == "leg_press" })
        #expect(planned.style == .single)
        #expect((60...65).contains(planned.load ?? 0))
        // Every set still counts for the muscles.
        #expect(try SharedTrainingDashboard().dashboard(data: data, now: now.addingTimeInterval(-6 * 86_400)).credits["quads"] == 1)
    }

    @Test func aNewStyleDoesNotHideTheTrend() throws {
        let latest = try workout(daysAgo: 1, [(.wide, 70, 10)])
        let earlier = [try workout(daysAgo: 4, [(.standard, 60, 20)]), try workout(daysAgo: 18, [(.standard, 65, 20)])]
        let sessions = ExerciseHistory().sessions(of: press, in: [latest] + earlier)
        #expect(ExerciseHistory.trendStyle(of: sessions) == .standard)
        #expect(ExerciseHistory.heaviestWeights(of: sessions) == [65, 60])
        #expect(ExerciseHistory.trendStyle(of: ExerciseHistory().sessions(of: press, in: [latest])) == .wide)
    }

    @Test func strengthTrendsKeepToOneStyle() throws {
        let data = TrainingData(workouts: [try workout(daysAgo: 14, [(.standard, 100, 10), (.standard, 100, 10)]),
                                           try workout(daysAgo: 7, [(.standard, 105, 10), (.standard, 105, 10), (.single, 60, 10)])])
        let series = try #require(try SharedTrainingAnalytics().analyze(data).strength.first { $0.id == "leg_press" })
        #expect(series.ser.map { ($0.v / 1.4).rounded() } == [100, 105])
    }
}
