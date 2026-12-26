import XCTest
@testable import TrainingCore

final class ChartPeriodTests: XCTestCase {
    func testAPeriodReachesBackItsMonths() throws {
        let now = try XCTUnwrap(MetricService.date("2026-12-25"))
        XCTAssertTrue(ChartPeriod.threeMonths.includes("2026-09-25", now: now))
        XCTAssertFalse(ChartPeriod.threeMonths.includes("2026-09-24", now: now))
        XCTAssertTrue(ChartPeriod.sixMonths.includes("2026-06-25", now: now))
        XCTAssertFalse(ChartPeriod.year.includes("2025-12-24", now: now))
        XCTAssertTrue(ChartPeriod.all.includes("2001-01-01", now: now))
    }
}
