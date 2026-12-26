import XCTest
@testable import TrainingCore

final class WorkoutRequestTests: XCTestCase {
    func testTheLengthComesFromTheWords() {
        XCTAssertEqual(WorkoutRequest.minutes(in: "a chest workout for 60 minutes"), 60)
        XCTAssertEqual(WorkoutRequest.minutes(in: "45-min legs"), 45)
        XCTAssertEqual(WorkoutRequest.minutes(in: "1.5 hours of back"), 90)
        XCTAssertEqual(WorkoutRequest.minutes(in: "half an hour, arms"), 30)
        XCTAssertNil(WorkoutRequest.minutes(in: "3 sets of bench"))
    }

    func testARequestBecomesACheckIn() {
        let request = WorkoutRequest(minutes: 30, focus: [.chest, .legs], onlyFocus: true, skipped: [.legs], sparesLowerBack: true)
        XCTAssertEqual(request.focus, [.chest], "What is left out is not put first")
        let checkIn = request.checkIn(from: WorkoutCheckIn(minutes: 60, sore: ["calves"]))
        XCTAssertEqual(checkIn.minutes, 30)
        XCTAssertEqual(checkIn.targets, ["chest"])
        XCTAssertEqual(checkIn.skip, ["quads", "hamstrings", "lowerBack"])
        XCTAssertEqual(checkIn.sore, ["calves"])
        XCTAssertTrue(WorkoutRequest().isEmpty)
    }

    func testARequestWithoutMusclesKeepsTheChosenOnes() {
        var chosen = WorkoutCheckIn()
        chosen.targets = ["chest"]
        chosen.onlyTargets = true
        let checkIn = WorkoutRequest(minutes: 45).checkIn(from: chosen)
        XCTAssertEqual(checkIn.targets, ["chest"])
        XCTAssertEqual(checkIn.onlyTargets, true)
    }

    func testAnotherAIIsToldTheLimits() {
        let request = WorkoutRequest(focus: [.chest], skipped: [.calves], gear: "dumbbells")
        let text = SessionExchange.briefing(data: TrainingData(), exercises: [], today: request.checkIn(from: WorkoutCheckIn())) { _ in [] }
        XCTAssertTrue(text.contains("- Train: full body, with these first: chest"))
        XCTAssertTrue(text.contains("- Leave out: calves"))
        XCTAssertTrue(text.contains("only dumbbells"))
    }

    func testThePlanKeepsToTheRequest() throws {
        let chest = WorkoutRequest(focus: [.chest], onlyFocus: true, gear: "bodyweight")
        let plan = try SharedWorkoutPlanner().plan(data: TrainingData(), checkIn: chest.checkIn(from: WorkoutCheckIn(minutes: 30)))
        XCTAssertFalse(plan.items.isEmpty)
        XCTAssertTrue(plan.items.allSatisfy { ["push_up", "wall_push"].contains($0.id) }, "\(plan.items.map(\.id))")
    }
}
