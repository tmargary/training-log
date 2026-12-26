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

    func testANightCountsOnceHoweverManyDevicesRecordedIt() {
        let evening = Calendar.current.date(bySettingHour: 23, minute: 0, second: 0, of: now)!
        let hour = { (hours: Double) in evening.addingTimeInterval(hours * 3600) }
        let nights = HealthExchange.nights([(hour(0), hour(3)), (hour(1), hour(4)), (hour(5), hour(7.5)), (hour(2), hour(2.5))])
        XCTAssertEqual(nights, [MetricService.day(hour(7)): 6.5])
    }

    func testANightFromHealthIsUpdatedUntilTheUserMakesItTheirs() throws {
        var data = TrainingData()
        let day = MetricService.day(now)
        XCTAssertEqual(HealthExchange.newNights([day: 6], in: data, taken: []), [day: 6])
        XCTAssertTrue(HealthExchange.newNights([day: 6], in: data, taken: [day]).isEmpty, "Deleted stays deleted")
        let stored = JSONValue.object(["hours": .numeric(6), "date": .string(day), "src": .string("health")])
        data.setRecord(stored, id: day, collection: "sleep")
        XCTAssertEqual(HealthExchange.newNights([day: 7.2], in: data, taken: [day]), [day: 7.2])
        let edited = try MetricService().record(kind: .sleep, date: day, values: ["hours": "8"], original: stored)
        data.setRecord(edited, id: day, collection: "sleep")
        XCTAssertTrue(HealthExchange.newNights([day: 7.2], in: data, taken: [day]).isEmpty)
    }

    func testOnlyWhatBeganInTheAppGoesOutAndADeletionFollows() {
        var data = TrainingData()
        let day = MetricService.day(now), next = MetricService.day(now.addingTimeInterval(86_400))
        data.setRecord(.object(["hours": .numeric(7), "date": .string(day)]), id: day, collection: "sleep")
        data.setRecord(.object(["hours": .numeric(8), "date": .string(next), "src": .string("health")]), id: next, collection: "sleep")
        let first = HealthExchange.outgoing(.sleep, field: "hours", in: data, since: now, sent: [:], taken: [])
        XCTAssertEqual(first.save, [day: 7])
        XCTAssertTrue(HealthExchange.outgoing(.sleep, field: "hours", in: data, since: now, sent: [day: 7], taken: []).save.isEmpty)
        data.setRecord(nil, id: day, collection: "sleep")
        XCTAssertEqual(HealthExchange.outgoing(.sleep, field: "hours", in: data, since: now, sent: [day: 7], taken: []).delete, [day])
    }
}
