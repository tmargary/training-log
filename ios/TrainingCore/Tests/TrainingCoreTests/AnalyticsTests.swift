import XCTest
@testable import TrainingCore

final class AnalyticsTests: XCTestCase {
    private let now = ISO8601DateFormatter().date(from: "2026-12-22T12:00:00Z")!
    func testWeightTrendAndIllnessExclusionsUseSharedRules() throws {
        var data = TrainingData(collections: ["settings": .object(["startDate": .string("2026-12-01")])])
        for (index, day) in [1, 4, 7, 10, 13, 16, 19].enumerated() {
            let date = String(format: "2026-12-%02d", day)
            data.setRecord(.object(["date": .string(date), "kg": .numeric(75 + Double(index) / 10)]), id: date, collection: "weights")
        }
        let service = SharedTrainingAnalytics()
        let original = try service.analyze(data, now: now)
        XCTAssertEqual(original.weights.count, 7)
        XCTAssertTrue(original.trend.enough)
        XCTAssertEqual(original.trend.n, 7)
        XCTAssertEqual(original.trend.kgWk ?? 0, 0.1 / 3 * 7, accuracy: 0.00001)
        data.collections["settings"] = .object(["startDate": .string("2026-12-01"), "events": .array([.object(["type": .string("sick"), "date": .string("2026-12-15")])])])
        let excluded = try service.analyze(data, now: now)
        XCTAssertEqual(excluded.trend.excl, 2)
        XCTAssertFalse(excluded.trend.enough)
        XCTAssertEqual(excluded.weights.count, 7, "Exclusion affects analysis, never stored history")
    }
    func testStrengthIgnoresDropSetsAndTimeUnits() throws {
        let source = Data(#"{"app":"w26","version":1,"sessions":{"a":{"id":"a","status":"done","date":"2026-12-01","exercises":[{"ex":"bench","sets":[{"done":true,"w":30,"r":8,"rir":2},{"done":true,"w":100,"r":10,"drop":true}]},{"ex":"plank","sets":[{"done":true,"seconds":45}]}]}}}"#.utf8)
        let data = try BackupService().preview(source, existing: TrainingData(), catalog: []).after
        let insights = try SharedTrainingAnalytics().analyze(data, now: now)
        XCTAssertEqual(insights.strength.count, 1)
        XCTAssertEqual(insights.strength.first?.id, "bench")
        XCTAssertEqual(insights.strength.first?.best.v, 40)
    }
}
