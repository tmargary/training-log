import XCTest
@testable import TrainingCore

final class PlannedDayTests: XCTestCase {
    /// Monday noon, away from midnight in every time zone the tests run in.
    private let now = Date(timeIntervalSince1970: 1_798_459_200)
    private func day(_ offset: Int) -> String { MetricService.day(Calendar.current.date(byAdding: .day, value: offset, to: now)!) }
    private func training(days: Int, goal: TrainingPreferences.Goal = .muscle) -> TrainingData {
        var data = TrainingData()
        var preferences = data.trainingPreferences
        preferences.days = days
        preferences.goal = goal
        preferences.start = now.addingTimeInterval(-28 * 86_400)
        data.setTrainingPreferences(preferences)
        return data
    }
    /// Definitions for whatever the planner picks. Only the unit matters here.
    private func definitions(_ data: TrainingData) throws -> [String: ExerciseDefinition] {
        var checkIn = WorkoutCheckIn(minutes: 60)
        checkIn.pool = true
        let ids = try SharedWorkoutPlanner().plan(data: data, checkIn: checkIn, now: now).candidates?.map(\.exercise) ?? []
        return Dictionary(ids.map { ($0.id, ExerciseDefinition(id: $0.id, en: $0.id, hy: $0.id, unit: $0.rir == nil ? .s : .reps)) }) { first, _ in first }
    }

    func testAPlannedDaySurvivesABackup() throws {
        var data = TrainingData()
        let planned = PlannedDay(day: day(2), groups: [.chest, .arms], minutes: 45, exercises: [.init(id: "bench", sets: 3, low: 8, high: 12, rir: 2, rest: 120)])
        try data.setPlannedDay(planned, now: now)
        let restored = try BackupService().preview(BackupService().exportWeb(data), existing: TrainingData(), catalog: []).after
        XCTAssertEqual(restored.plannedDays, [planned])
    }

    func testMovingSwapsWithAnotherPlannedDay() throws {
        var data = TrainingData()
        try data.setPlannedDay(PlannedDay(day: day(1), groups: [.legs], minutes: 30), now: now)
        try data.setPlannedDay(PlannedDay(day: day(3), groups: [.chest], minutes: 60), now: now)
        try data.movePlannedDay(day(1), to: day(3), now: now)
        XCTAssertEqual(data.plannedDay(on: day(3))?.groups, [.legs])
        XCTAssertEqual(data.plannedDay(on: day(1))?.groups, [.chest])
        try data.movePlannedDay(day(3), to: day(5), now: now)
        XCTAssertEqual(data.plannedDays.map(\.day), [day(1), day(5)])
    }

    func testMissedDaysAreOfferedForAWeek() throws {
        var data = TrainingData()
        try data.setPlannedDay(PlannedDay(day: day(-9), minutes: 30), now: now.addingTimeInterval(-9 * 86_400))
        try data.setPlannedDay(PlannedDay(day: day(-1), minutes: 30), now: now)
        XCTAssertEqual(data.plannedDays.map(\.day), [day(-1)], "Older days are forgotten")
        XCTAssertEqual(data.missedDays(now: now).map(\.day), [day(-1)])
    }

    func testAWeekIsFilledAroundOwnDays() throws {
        var data = training(days: 3)
        let exercises = try definitions(data)
        try data.setPlannedDay(PlannedDay(day: day(1), groups: [.arms], minutes: 20), now: now)
        let filled = try WeekPlanner().fillWeek(data, exercises: exercises, now: now)
        XCTAssertEqual(filled.plannedDays.count, 3)
        XCTAssertEqual(filled.plannedDay(on: day(1))?.groups, [.arms])
        XCTAssertTrue(filled.plannedDays.filter { $0.day != day(1) }.allSatisfy { !$0.exercises.isEmpty })
        XCTAssertEqual(try WeekPlanner().fillWeek(filled, exercises: exercises, now: now).plannedDays, filled.plannedDays, "A full week stays as it is")
    }

    func testMoreThanThreeDaysAlternateHalves() throws {
        let data = training(days: 4)
        let filled = try WeekPlanner().fillWeek(data, exercises: definitions(data), now: now)
        XCTAssertEqual(filled.plannedDays.map(\.groups), [TrainingPreferences.Priority.upperBody, TrainingPreferences.Priority.lowerBody,
                                                         TrainingPreferences.Priority.upperBody, TrainingPreferences.Priority.lowerBody])
        XCTAssertTrue(filled.workouts.isEmpty, "Workouts that were only expected are not stored")
    }

    func testExpectedWorkoutsCountEverySet() throws {
        var data = TrainingData()
        try data.setPlannedDay(PlannedDay(day: day(1), minutes: 30, exercises: [.init(id: "bench", sets: 3, low: 8, high: 12, rir: 2, rest: 120)]), now: now)
        let bench = ExerciseDefinition(id: "bench", en: "Bench", hy: "Bench", unit: .reps)
        let expected = try WeekPlanner.expecting(data, before: day(2), exercises: ["bench": bench], now: now)
        XCTAssertEqual(expected.workouts.first?.loggedSets, 3)
        XCTAssertTrue(try WeekPlanner.expecting(data, before: day(1), exercises: ["bench": bench], now: now).workouts.isEmpty)
    }

    func testWeightsAreChosenOnTheDay() throws {
        let start = now.addingTimeInterval(-3 * 86_400)
        var workout = WorkoutSession(startedAt: start)
        try workout.addExercise(ExerciseDefinition(id: "bench", en: "Bench", hy: "Bench", unit: .reps), at: start)
        try workout.logSet(exerciseID: workout.exercises[0].id, setID: workout.exercises[0].sets[0].id, weightKg: 60, amount: 9, rir: 2, at: start)
        try workout.finish(at: start.addingTimeInterval(1800))
        let planned = [PlannedDay.Exercise(id: "bench", sets: 3, low: 8, high: 12, rir: 2, rest: 120), .init(id: "own-lift", sets: 2, low: 8, high: 12, rir: 2, rest: 90)]
        let items = try SharedWorkoutPlanner().prescribe(planned, data: TrainingData(workouts: [workout]), now: now)
        XCTAssertEqual(items.map(\.id), ["bench", "own-lift"])
        XCTAssertEqual(items[0].load, 60)
        XCTAssertEqual(items[0].sets, 3)
        XCTAssertNil(items[1].load)
    }

    func testTheAIHearsAboutTheNextTwoDays() throws {
        var data = TrainingData()
        try data.setPlannedDay(PlannedDay(day: day(1), groups: [.legs], minutes: 60), now: now)
        try data.setPlannedDay(PlannedDay(day: day(4), groups: [.chest], minutes: 60), now: now)
        let next = try XCTUnwrap(AIWorkout.plannedNext(data, now: now))
        XCTAssertTrue(next.contains(day(1)) && next.contains("quads"))
        XCTAssertFalse(next.contains(day(4)))
        XCTAssertTrue(SessionExchange.briefing(data: data, exercises: [], now: now) { _ in [] }.contains("## Planned next"))
        XCTAssertNil(AIWorkout.plannedNext(TrainingData(), now: now))
    }

    // MARK: Gaining weight

    /// Weigh-ins every third day that change by this much a week, up to 60 kg today.
    private func weighed(_ weekly: Double, goal: TrainingPreferences.Goal = .gain, count: Int = 9) -> TrainingData {
        var data = training(days: 3, goal: goal)
        for index in 0..<count {
            let kg = 60 - weekly * Double(index * 3) / 7
            data.setRecord(.object(["date": .string(day(-index * 3)), "kg": .numeric(kg)]), id: day(-index * 3), collection: "weights")
        }
        return data
    }

    func testThePaceIsJudgedByBodyWeight() throws {
        let cases: [(Double, WeightGain.Pace)] = [(0, .slow), (0.22, .onTrack), (0.6, .fast)]
        for (weekly, pace) in cases {
            let gain = try XCTUnwrap(WeightGain(data: weighed(weekly), now: now))
            XCTAssertEqual(try XCTUnwrap(gain.weekly), weekly, accuracy: 0.02)
            XCTAssertEqual(gain.pace, pace)
        }
        XCTAssertEqual(WeightGain(data: weighed(0.2, count: 3), now: now)?.pace, .unknown, "Three weigh-ins are no trend")
        XCTAssertEqual(WeightGain(data: weighed(0), now: now)?.protein, 96...132)
        XCTAssertNil(WeightGain(data: TrainingData(), now: now))
    }

    func testTheGoalReachesBothAIRequestsAndTrainsLikeMuscle() throws {
        let data = weighed(0), muscle = weighed(0, goal: .muscle)
        XCTAssertEqual(data.trainingPreferences.goal, .gain)
        var checkIn = WorkoutCheckIn(minutes: 45)
        checkIn.pool = true
        let plan = try SharedWorkoutPlanner().plan(data: data, checkIn: checkIn, now: now)
        XCTAssertEqual(plan.items, try SharedWorkoutPlanner().plan(data: muscle, checkIn: checkIn, now: now).items)
        for text in [AIWorkout.prompt(plan: plan, data: data, checkIn: checkIn, name: { $0 }, now: now),
                     SessionExchange.briefing(data: data, exercises: [], now: now) { _ in [] }] {
            XCTAssertTrue(text.contains("gain body weight and muscle") && text.contains("below the target"), text)
        }
        XCTAssertFalse(AIWorkout.prompt(plan: plan, data: muscle, checkIn: checkIn, name: { $0 }, now: now).contains("target"))
    }
}
