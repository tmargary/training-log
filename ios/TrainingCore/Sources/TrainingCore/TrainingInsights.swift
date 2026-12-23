import Foundation

public struct TrainingInsights: Decodable, Sendable {
    public struct Weight: Decodable, Identifiable, Sendable {
        public var id: String { date }
        public let date: String
        public let kg: Double
        public let avg: Double
        public let n: Int
    }
    public struct Trend: Decodable, Sendable {
        public let n: Int
        public let span: Double
        public let excl: Int
        public let enough: Bool
        public let pct: Double?
        public let se: Double?
        public let kgWk: Double?
    }
    public struct Strength: Decodable, Identifiable, Sendable {
        public struct Point: Decodable, Sendable { public let date: String; public let v: Double }
        public let id: String
        public let ser: [Point]
        public let best: Point
    }
    public let weights: [Weight]
    public let trend: Trend
    public let strength: [Strength]
    /// Weigh-ins far from their neighbours, by date, with the difference in kilograms.
    public let outliers: [String: Double]
}

public protocol TrainingAnalyzing: Sendable {
    func analyze(_ data: TrainingData, now: Date) throws -> TrainingInsights
}

public struct SharedTrainingAnalytics: TrainingAnalyzing {
    public init() {}
    public func analyze(_ data: TrainingData, now: Date = Date()) throws -> TrainingInsights {
        let backup = try JSONDecoder().decode(JSONValue.self, from: BackupService().exportWeb(data))
        struct Input: Encodable { let backup: JSONValue; let now: Double }
        let input = try JSONEncoder().encode(Input(backup: backup, now: now.timeIntervalSince1970 * 1000))
        return try JSONDecoder().decode(TrainingInsights.self, from: BundledTrainingRules.call("nativeInsights", input: input))
    }
}
