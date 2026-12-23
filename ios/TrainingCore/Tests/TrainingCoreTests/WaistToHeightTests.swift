import Testing
@testable import TrainingCore

struct WaistToHeightTests {
    private func data(height: JSONValue, waists: [String: Double]) -> TrainingData {
        TrainingData(collections: [
            "settings": .object(["heightCm": height]),
            "body": .object(waists.mapValues { .object(["waist": .numeric($0)]) }.merging(["2026-12-30": .object(["chest": .number(100)])]) { first, _ in first })
        ])
    }

    @Test func `uses the latest waist measurement`() {
        let result = data(height: .number(180), waists: ["2026-12-01": 99, "2026-12-08": 90]).waistToHeight
        #expect(result == WaistToHeight(ratio: 0.5, waist: 90, day: "2026-12-08"))
    }

    @Test(arguments: [JSONValue.null, .number(0), .number(300)])
    func `needs a plausible height`(height: JSONValue) {
        #expect(data(height: height, waists: ["2026-12-01": 90]).waistToHeight == nil)
    }

    @Test func `needs a waist measurement`() {
        #expect(data(height: .number(180), waists: [:]).waistToHeight == nil)
    }
}
