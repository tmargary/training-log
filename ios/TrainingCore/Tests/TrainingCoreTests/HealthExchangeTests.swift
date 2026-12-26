import XCTest
@testable import TrainingCore

final class HealthExchangeTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1796126400)

    private func workout(at start: Date) throws -> WorkoutSession {
        var session = WorkoutSession(startedAt: start)
        try session.addExercise(ExerciseDefinition(id: "bench", en: "Bench", hy: "Bench", unit: .reps), at: start)
        try session.addSet(to: session.exercises[0].id, at: start)
        try session.logSet(exerciseID: session.exercises[0].id, setID: session.exercises[0].sets[0].id, weightKg: 60, amount: 8, rir: 2, at: start)
        try session.finish(at: start.addingTimeInterval(1800))
        return session
    }

    func testEachFinishedWorkoutIsSentOnceAndADeletedOneIsTakenBack() throws {
        let old = try workout(at: now.addingTimeInterval(-86_400)), new = try workout(at: now.addingTimeInterval(60))
        let data = TrainingData(workouts: [old, new])
        let first = HealthExchange.changes(in: data, since: now, sent: [:])
        XCTAssertEqual(first.save.map(\.id), [new.id])
        let sent = [new.id.uuidString: first.save[0].version]
        XCTAssertTrue(HealthExchange.changes(in: data, since: now, sent: sent).save.isEmpty)
        XCTAssertEqual(HealthExchange.changes(in: TrainingData(workouts: [old]), since: now, sent: sent).delete, [new.id.uuidString])
    }

    func testAWeightFromHealthFillsOnlyAnEmptyDayOnce() {
        var data = TrainingData()
        let day = MetricService.day(now), before = MetricService.day(now.addingTimeInterval(-86_400))
        data.setRecord(.object(["kg": .numeric(80), "date": .string(before)]), id: before, collection: "weights")
        let samples = [(date: now.addingTimeInterval(-86_400), kg: 70.0), (date: now.addingTimeInterval(1), kg: 72.44), (date: now, kg: 71.0)]
        XCTAssertEqual(HealthExchange.newWeights(samples, in: data, taken: []), [day: 72.4])
        XCTAssertTrue(HealthExchange.newWeights(samples, in: data, taken: [day]).isEmpty)
    }
}
