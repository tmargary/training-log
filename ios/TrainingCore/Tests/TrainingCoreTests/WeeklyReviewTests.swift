import Foundation
import Testing
@testable import TrainingCore

struct WeeklyReviewTests {
    private let now = Date()
    private let bench = ExerciseDefinition(id: "bench", en: "Barbell Bench Press", hy: "Մամլում", unit: .reps)
    private let squat = ExerciseDefinition(id: "squat", en: "Squat", hy: "Կքանիստ", unit: .reps)
    private let profiles = ["bench": ExerciseProfile(roles: ["chest": 1, "shoulders": 0.5]), "squat": ExerciseProfile(roles: ["quads": 1, "glutes": 1, "hamstrings": 0.5])]

    private func day(_ ago: Int) -> Date { Calendar.current.date(byAdding: .day, value: -ago, to: now)! }

    private func data(_ workouts: [(ago: Int, exercise: ExerciseDefinition, weight: Double, sets: Int)]) throws -> TrainingData {
        var data = TrainingData()
        data.workouts = try workouts.map { item in
            let start = day(item.ago)
            var session = WorkoutSession(startedAt: start)
            session.exercises = [WorkoutExercise(definition: item.exercise, sets: (0..<item.sets).map { _ in WorkoutSet(weight: item.weight, amount: 8, rir: 2, loggedAt: start) })]
            try session.finish(at: start)
            return session
        }
        return data
    }

    @Test func theWeekIsComparedWithTheOneBefore() throws {
        let data = try data([(0, bench, 62.5, 3), (3, squat, 100, 3), (6, bench, 60, 4), (7, bench, 57.5, 3), (13, squat, 95, 2), (14, squat, 90, 5)])
        let review = WeeklyReview(data: data, profiles: profiles, now: now)
        let volume: Double = 1500 + 2400 + 1920
        #expect(review.week == WeeklyReview.Week(workouts: 3, sets: 10, volume: volume))
        #expect(review.before.workouts == 2 && review.before.sets == 5)
        #expect(review.insights.contains(.sets(now: 10, before: 5)))
        #expect(review.insights.contains(.short(muscle: "lats", sets: 0, target: 10)))
        #expect(review.insights.contains(.effort(reserve: 2)))
        guard case .record(let exercise, let max, let before, let count)? = review.insights.first else { Issue.record("The record comes first"); return }
        #expect(exercise == bench && count == 2)
        // From the best before this week to the best of it, over two records.
        #expect(abs(before - 57.5 * 4 / 3) < 0.01 && abs(max - 62.5 * 4 / 3) < 0.01)
    }

    @Test func aDeloadWeekIsNotShortOfSets() throws {
        let review = WeeklyReview(data: try data([(1, bench, 40, 2)]), profiles: profiles, isDeload: true, now: now)
        #expect(!review.insights.contains { if case .short = $0 { true } else { false } })
    }

    @Test func aMuscleIsNotCalledShortDuringAWorkout() throws {
        var data = try data([(1, bench, 40, 2)])
        data.workouts.append(WorkoutSession(startedAt: now))
        #expect(!WeeklyReview(data: data, profiles: profiles, now: now).insights.contains { if case .short = $0 { true } else { false } })
    }

    @Test func aWeekWithoutWorkoutsCountsTheDays() throws {
        #expect(WeeklyReview(data: try data([(9, bench, 60, 3)]), profiles: profiles, now: now).insights == [.pause(days: 9)])
        #expect(WeeklyReview(data: TrainingData(), profiles: profiles, now: now).insights.isEmpty)
    }

    @Test func sleepAndWeightNeedEnoughDays() {
        var data = TrainingData()
        func add(_ ago: Int, kg: Double, hours: Double) {
            let id = MetricService.day(day(ago))
            data.setRecord(.object(["date": .string(id), "kg": .numeric(kg)]), id: id, collection: "weights")
            data.setRecord(.object(["date": .string(id), "hours": .numeric(hours)]), id: id, collection: "sleep")
        }
        add(0, kg: 80, hours: 6); add(1, kg: 80.4, hours: 8)
        #expect(WeeklyReview(data: data, profiles: [:], now: now).insights.isEmpty)
        add(2, kg: 80.2, hours: 7); add(8, kg: 80.6, hours: 5); add(9, kg: 80.6, hours: 5)
        let insights = WeeklyReview(data: data, profiles: [:], now: now).insights
        #expect(insights.first == .sleep(hours: 7, short: 1, nights: 3))
        guard case .weight(let change)? = insights.last else { Issue.record("Weight is compared"); return }
        #expect(abs(change + 0.4) < 0.001)
    }

    @Test(arguments: [("You did 3 workouts. Add rows.", true), ("You lifted 2,400 kg.", true), ("You did 4 workouts.", false), ("Aim for 8.5 hours.", false), ("  ", false)])
    func aSentenceMayOnlyNameKnownNumbers(text: String, holds: Bool) {
        #expect((WeeklyReview.checked(text, against: ["3 workouts", "2400 kg lifted"]) != nil) == holds)
    }

    @Test func everyDayAsksAnew() throws {
        let data = try data([(1, bench, 60, 3)])
        let today = WeeklyReview(data: data, profiles: profiles, now: now), tomorrow = WeeklyReview(data: data, profiles: profiles, now: day(-1))
        #expect(today.prompt(facts: ["a", "b"], goal: "strength") == "Date: \(today.day). Goal: strength.\n1. a\n2. b")
        #expect(today.prompt(facts: ["a"], goal: "strength") != tomorrow.prompt(facts: ["a"], goal: "strength"))
    }
}
