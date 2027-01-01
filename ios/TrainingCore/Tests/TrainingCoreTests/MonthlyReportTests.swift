import Foundation
import Testing
@testable import TrainingCore

struct MonthlyReportTests {
    private let bench = ExerciseDefinition(id: "bench", en: "Barbell Bench Press", hy: "Մամլում", unit: .reps)
    private let squat = ExerciseDefinition(id: "squat", en: "Squat", hy: "Կքանիստ", unit: .reps)
    private let pullup = ExerciseDefinition(id: "pullup", en: "Pull-up", hy: "Ձգում", unit: .reps)
    private let plank = ExerciseDefinition(id: "plank", en: "Plank", hy: "Պլանկ", unit: .s)
    private let profiles = [
        "bench": ExerciseProfile(roles: ["chest": 1, "triceps": 0.5, "shoulders": 0.5]),
        "squat": ExerciseProfile(roles: ["quads": 1, "glutes": 1, "hamstrings": 0.5]),
        "pullup": ExerciseProfile(roles: ["lats": 1, "biceps": 0.5], noEstimate: true)
    ]
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Yerevan")!
        return calendar
    }()

    private typealias Entry = (exercise: ExerciseDefinition, sets: [WorkoutSet])

    /// Noon of a day such as `2026-12-05`.
    private func date(_ day: String) -> Date {
        let parts = day.split(separator: "-").compactMap { Int($0) }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))!
    }

    private func sets(_ weight: Double?, _ amount: Double = 8, count: Int = 3, style: SetStyle = .standard) -> [WorkoutSet] {
        (0..<count).map { _ in
            var set = WorkoutSet(weight: weight, amount: amount, rir: 2, loggedAt: date("2026-01-01"))
            if style != .standard { set.style = style }
            return set
        }
    }

    private func workout(_ day: String, minutes: Double = 60, _ entries: [Entry]) throws -> WorkoutSession {
        var session = WorkoutSession(startedAt: date(day))
        session.exercises = entries.map { WorkoutExercise(definition: $0.exercise, sets: $0.sets) }
        try session.finish(at: date(day).addingTimeInterval(minutes * 60))
        return session
    }

    private func report(_ month: String, _ workouts: [WorkoutSession], now: String = "2027-01-01") -> MonthlyReport {
        MonthlyReport(month: date(month), workouts: workouts, profiles: profiles, aliases: ["flat bench": "bench"], now: date(now), calendar: calendar)
    }

    @Test func aMonthIsComparedWithTheOneBefore() throws {
        let workouts = [
            try workout("2026-11-10", minutes: 50, [(bench, sets(60))]),
            try workout("2026-11-30", minutes: 40, [(squat, sets(100, count: 2))]),
            try workout("2026-12-01", minutes: 45, [(bench, sets(62.5)), (squat, sets(100, count: 1))]),
            try workout("2027-01-01", [(bench, sets(60, count: 5))])
        ]
        let december = report("2026-12-31", workouts)
        #expect(december.month == calendar.startOfDay(for: date("2026-12-01")))
        #expect(december.totals == .init(workouts: 1, minutes: 45, volume: 1500 + 800, sets: 4))
        #expect(december.before == .init(workouts: 2, minutes: 90, volume: 1440 + 1600, sets: 5))
        #expect(december.comparedDays == nil)
        #expect(december.days == [calendar.startOfDay(for: date("2026-12-01"))])
        #expect(december.totals.value(.volume) == 2300 && december.totals.value(.minutes) == 45)
    }

    @Test func aRunningMonthIsComparedWithAsManyDays() throws {
        let workouts = try ["2026-11-02", "2026-11-14", "2026-11-15", "2026-12-03"].map { try workout($0, [(bench, sets(60))]) }
        let running = report("2026-12-01", workouts, now: "2026-12-14")
        #expect(running.comparedDays == 14)
        #expect(running.totals.workouts == 1 && running.before.workouts == 2)
        #expect(running.regionsBefore[.chest] == 6)
        // The whole of a shorter month.
        #expect(report("2026-12-01", workouts, now: "2026-12-30").comparedDays == nil)
        #expect(report("2026-11-01", workouts, now: "2026-12-14").comparedDays == nil)
    }

    @Test func theChartStaysInPlaceForNeighbouringMonths() throws {
        let workouts = try ["2025-11-02", "2026-03-14", "2026-12-15"].map { try workout($0, [(bench, sets(60))]) }
        let december = report("2026-12-01", workouts, now: "2026-12-20"), march = report("2026-03-01", workouts, now: "2026-12-20")
        #expect(december.year.map(\.id) == march.year.map(\.id))
        #expect(december.year.count == 12 && december.year.last?.id == december.month)
        #expect(december.year.map(\.totals.workouts) == [0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1])
        let older = report("2025-11-01", workouts, now: "2026-12-20")
        #expect(older.year.count == 12 && older.year[10].id == older.month && older.year[10].totals.workouts == 1)
    }

    @Test func theFirstDaysOfAMonthOpenTheOneBefore() throws {
        let workouts = try ["2026-10-02", "2026-12-15"].map { try workout($0, [(bench, sets(60))]) }
        let now = date("2027-01-01")
        #expect(MonthlyReport.latest(in: workouts, now: now, calendar: calendar) == calendar.startOfDay(for: date("2026-12-01")))
        #expect(MonthlyReport.months(in: workouts, now: now, calendar: calendar) == ["2026-10-01", "2026-11-01", "2026-12-01", "2027-01-01"].map { calendar.startOfDay(for: date($0)) })
        #expect(MonthlyReport.latest(in: [], now: now, calendar: calendar) == nil && MonthlyReport.months(in: [], now: now, calendar: calendar).isEmpty)
    }

    @Test func recordsBeatEverySessionBefore() throws {
        let december = report("2026-12-01", [
            try workout("2026-10-05", [(bench, sets(60) + sets(50, 12, count: 1)), (squat, sets(120))]),
            try workout("2026-12-02", [(bench, sets(62.5)), (squat, sets(110))]),
            // The name from another app is the same exercise.
            try workout("2026-12-09", [(ExerciseDefinition(id: "Flat-Bench", en: "Flat Bench", hy: "", unit: .reps), sets(65))]),
            try workout("2027-01-01", [(bench, sets(100))])
        ])
        #expect(december.records.count == 1 && december.recordCount == 2)
        let records = try #require(december.records.first).records
        #expect(records.map(\.kind) == [.weight, .estimate])
        // From the best before the month to the best of it, over two records.
        #expect(records[0].now == 65 && records[0].before == 60)
        #expect(abs(records[1].now - 65 * 4 / 3) < 0.01 && abs(records[1].before - 80) < 0.01)
    }

    @Test func aFirstTimeIsNoRecordAndStylesAreKeptApart() throws {
        let workouts = [
            try workout("2026-11-05", [(bench, sets(80))]),
            try workout("2026-12-05", [(bench, sets(90, style: .narrow)), (squat, sets(200))])
        ]
        #expect(report("2026-12-01", workouts).records.isEmpty)
        let again = report("2026-12-01", workouts + [try workout("2026-12-12", [(bench, sets(95, style: .narrow))])])
        #expect(again.records.first?.records.map(\.style) == [.narrow, .narrow, .narrow])
        #expect(again.records.first?.records.first?.before == 90)
    }

    @Test func exercisesWithoutAWeightCountTheirAmount() throws {
        let workouts = [
            try workout("2026-11-05", [(pullup, sets(nil, 8)), (plank, sets(nil, 60))]),
            try workout("2026-12-05", [(pullup, sets(nil, 10)), (plank, sets(nil, 90))])
        ]
        let records = report("2026-12-01", workouts).records
        #expect(records.map(\.exercise.id) == ["plank", "pullup"])
        #expect(records.map(\.records) == [[.init(kind: .amount, style: .standard, now: 90, before: 60)], [.init(kind: .amount, style: .standard, now: 10, before: 8)]])
        // With a weight, fewer repetitions are harder, and this exercise has no useful estimate.
        let weighted = workouts + [try workout("2026-12-10", [(pullup, sets(5, 6))]), try workout("2026-12-17", [(pullup, sets(10, 6))])]
        #expect(report("2026-12-01", weighted).records.first { $0.exercise == pullup }?.records.map(\.kind) == [.weight, .volume])
    }

    @Test func musclesCountHalfWhenTheyAssistAndASetOncePerRegion() throws {
        let december = report("2026-12-01", [
            try workout("2026-11-05", [(pullup, sets(nil, count: 4))]),
            try workout("2026-12-05", [(bench, sets(60)), (squat, sets(100, count: 2))])
        ])
        #expect(december.muscles == ["chest": 3, "triceps": 1.5, "shoulders": 1.5, "quads": 2, "glutes": 2, "hamstrings": 1])
        #expect(december.regions == [MonthlyReport.Region.chest: 3, .arms: 1.5, .shoulders: 1.5, .legs: 2])
        #expect(december.regionsBefore == [MonthlyReport.Region.back: 4, .arms: 2])
        let muscles = MonthlyReport.Region.allCases.flatMap(\.muscles)
        #expect(Set(muscles).count == 15 && muscles.count == 15)
    }

    @Test func exercisesAreRankedByWorkouts() throws {
        let top = report("2026-12-01", [
            try workout("2026-12-01", [(squat, sets(100, count: 8)), (bench, sets(60))]),
            try workout("2026-12-05", [(bench, sets(60)), (bench, sets(50, count: 1))]),
            try workout("2026-12-09", [(squat, sets(100, count: 1)), (pullup, [WorkoutSet()])])
        ]).exercises
        // Equally many workouts, so the sets decide. An exercise that was only planned is left out.
        #expect(top.map(\.exercise.id) == ["squat", "bench"])
        #expect(top.map(\.workouts) == [2, 2] && top.map(\.sets) == [9, 7])
    }

    @Test func weeksInARowEndWithTheMonth() throws {
        // Mondays: 30 November, 7, 14, 21 and 28 December.
        func streak(_ days: [String], month: String = "2026-12-01", now: String = "2027-01-20") throws -> Int {
            report(month, try days.map { try workout($0, [(bench, sets(60))]) }, now: now).streak
        }
        #expect(try streak(["2026-12-06", "2026-12-07", "2026-12-16", "2026-12-27"]) == 4, "The last week of the month is still open")
        #expect(try streak(["2026-12-06", "2026-12-16", "2026-12-23", "2026-12-31"]) == 3)
        #expect(try streak(["2026-12-06", "2026-12-20"]) == 0)
        #expect(try streak(["2026-12-27", "2027-01-02"]) == 1, "Later workouts do not count")
        #expect(try streak(["2026-12-02", "2026-12-09"], now: "2026-12-14") == 2)
    }

    @Test func anEmptyMonthHasNothing() {
        let empty = report("2026-12-01", [])
        #expect(empty.totals == .init() && empty.before == .init() && empty.records.isEmpty && empty.exercises.isEmpty && empty.streak == 0 && empty.days.isEmpty)
    }
}
