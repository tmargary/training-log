import XCTest
@testable import TrainingCore

final class AIWorkoutTests: XCTestCase {
    private func plan(_ minutes: Int, targets: [String]? = nil) throws -> (plan: WorkoutPlan, checkIn: WorkoutCheckIn) {
        var checkIn = WorkoutCheckIn(minutes: minutes)
        checkIn.targets = targets
        checkIn.onlyTargets = targets == nil ? nil : true
        checkIn.pool = true
        return (try SharedWorkoutPlanner().plan(data: TrainingData(), checkIn: checkIn), checkIn)
    }

    func testTheModelSeesTheExercisesAndTheRequest() throws {
        let made = try plan(45, targets: ["chest"])
        let candidates = try XCTUnwrap(made.plan.candidates)
        XCTAssertFalse(candidates.isEmpty)
        XCTAssertTrue(candidates.allSatisfy { $0.roles["chest"] == 1 })
        let text = AIWorkout.prompt(plan: made.plan, data: TrainingData(), checkIn: made.checkIn, name: { $0 })
        XCTAssertTrue(text.contains("45 minutes") && text.contains("Train only: chest") && text.contains("1. "))
    }

    func testTheRulesCanBeRewrittenAndRestored() {
        var data = TrainingData()
        XCTAssertEqual(data.coachingRules, AIWorkout.defaultRules)
        XCTAssertLessThanOrEqual(AIWorkout.defaultRules.count, AIWorkout.rulesLimit)
        data.coachingRules = "Legs only on Fridays."
        XCTAssertTrue(AIWorkout.instructions(rules: data.coachingRules).contains("Legs only on Fridays."))
        data.coachingRules = "  "
        XCTAssertEqual(data.coachingRules, AIWorkout.defaultRules)
    }

    func testAnAnswerIsKeptWithinTheRules() throws {
        let made = try plan(30)
        let result = AIWorkout.assemble(picks: [2, 2, 999, 1], from: made.plan, minutes: 30)
        XCTAssertFalse(result.items.isEmpty)
        XCTAssertLessThanOrEqual(result.minutes, 30)
        XCTAssertEqual(Set(result.items.map(\.id)).count, result.items.count)
        XCTAssertEqual(AIWorkout.assemble(picks: [], from: made.plan, minutes: 30).items, made.plan.items)
    }

    private let now = Date(timeIntervalSince1970: 1796126400)

    /// One finished bench session: 60 kg for 12, with one repetition left.
    private func benched(daysAgo: Int, target: Int? = nil) throws -> TrainingData {
        let start = now.addingTimeInterval(Double(-daysAgo) * 86_400)
        let prescription = target.map {
            PlannedExercise(id: "bench", sets: 1, low: 8, high: 12, rir: $0, rest: 120, load: 60, amount: 12, amounts: nil, reason: "", style: nil)
        }
        var workout = WorkoutSession(startedAt: start)
        try workout.addExercise(ExerciseDefinition(id: "bench", en: "Bench", hy: "Bench", unit: .reps), prescription: prescription, at: start)
        if workout.exercises[0].sets.isEmpty { try workout.addSet(to: workout.exercises[0].id, at: start) }
        try workout.logSet(exerciseID: workout.exercises[0].id, setID: workout.exercises[0].sets[0].id, weightKg: 60, amount: 12, rir: 1, at: start)
        try workout.finish(at: start.addingTimeInterval(1800))
        return TrainingData(workouts: [workout])
    }

    func testBothRequestsCarryPastSetsAndSayWhatHardMeans() throws {
        var checkIn = WorkoutCheckIn(minutes: 45, energy: "high")
        checkIn.pool = true
        let data = try benched(daysAgo: 2)
        let plan = try SharedWorkoutPlanner().plan(data: data, checkIn: checkIn, now: now)
        let prompt = AIWorkout.prompt(plan: plan, data: data, checkIn: checkIn, name: { $0 }, now: now)
        XCTAssertTrue(prompt.contains("2 days ago: bench 60x12@1"))
        XCTAssertTrue(prompt.contains("1–2 reps left in reserve"))
        let briefing = SessionExchange.briefing(data: data, exercises: [], for: .now(checkIn), now: now) { _ in [] }
        XCTAssertTrue(briefing.contains("60x12@1") && briefing.contains("1–2 reps left in reserve"))
        let older = SessionExchange.briefing(data: try benched(daysAgo: 20), exercises: [], now: now) { _ in [] }
        XCTAssertTrue(older.contains("20 days ago: 60x12@1"))
    }

    func testAHardDayEndsCloserToFailureWithMoreSetsOnTheMainLifts() throws {
        let planner = SharedWorkoutPlanner()
        let normal = try planner.plan(data: TrainingData(), checkIn: WorkoutCheckIn(minutes: 60), now: now)
        let hard = try planner.plan(data: TrainingData(), checkIn: WorkoutCheckIn(minutes: 60, energy: "high"), now: now)
        XCTAssertLessThanOrEqual(hard.minutes, 60)
        XCTAssertTrue(hard.items.contains { $0.sets >= 3 })
        XCTAssertLessThan(try XCTUnwrap(hard.items.compactMap(\.rir).max()), try XCTUnwrap(normal.items.compactMap(\.rir).max()))
    }

    func testAHardDayPutsTheBigLiftsFirst() throws {
        var checkIn = WorkoutCheckIn(minutes: 60, energy: "high")
        checkIn.pool = true
        let plan = try SharedWorkoutPlanner().plan(data: TrainingData(), checkIn: checkIn, now: now)
        let compound = Set(try XCTUnwrap(plan.candidates).filter(\.compound).map(\.exercise.id))
        XCTAssertGreaterThan(plan.items.filter { compound.contains($0.id) }.count * 2, plan.items.count)
        XCTAssertTrue(plan.items.contains { $0.id == "squat" })
    }

    func testBothCreatorsGoFromTheHardestLiftDown() throws {
        var checkIn = WorkoutCheckIn(minutes: 60, energy: "high")
        checkIn.pool = true
        let plan = try SharedWorkoutPlanner().plan(data: TrainingData(), checkIn: checkIn, now: now)
        let candidates = try XCTUnwrap(plan.candidates)
        // Even a model that picks only small exercises gives a hard day its big lifts.
        let small = candidates.indices.filter { !candidates[$0].compound }.map { $0 + 1 }
        XCTAssertFalse(small.isEmpty)
        let made = AIWorkout.assemble(picks: small, from: plan, minutes: 60, hard: true)
        XCTAssertLessThanOrEqual(made.minutes, 60)
        for items in [plan.items, made.items] {
            let lifts = items.compactMap { item in candidates.first { $0.exercise.id == item.id } }
            XCTAssertGreaterThanOrEqual(lifts.filter(\.compound).count, 4)
            XCTAssertGreaterThanOrEqual(try XCTUnwrap(lifts.first).difficulty, 4)
            let order = lifts.filter(\.compound).map(\.difficulty)
            XCTAssertEqual(order, order.sorted(by: >))
            XCTAssertEqual(lifts.prefix(order.count).map(\.compound), Array(repeating: true, count: order.count))
        }
    }

    func testTheExportKeepsWhatASetAimedFor() throws {
        let exported = try JSONDecoder().decode(JSONValue.self, from: BackupService().exportWeb(try benched(daysAgo: 2, target: 1)))
        let session = try XCTUnwrap(exported["sessions"].object?.values.first)
        XCTAssertEqual(session["exercises"].array?.first?["targetRir"].number, 1)
    }
}
