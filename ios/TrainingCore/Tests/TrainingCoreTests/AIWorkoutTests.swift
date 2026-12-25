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
}
