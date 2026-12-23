import Foundation

public struct TrainingDashboard: Decodable, Sendable {
    public struct Program: Decodable, Sendable {
        public struct Milestone: Decodable, Sendable, Identifiable {
            public var id: String { date + kind }
            public let date: String
            public let kind: String
            public let week: Int?
            public let days: Int
        }
        public let week: Int
        public let completed: Int
        public let target: Int
        public let streak: Int
        public let totalWeeks: Int?
        public let deload: Bool
        public let deloadWeeks: [Int]
        public let milestones: [Milestone]
        public let weightChange: Double?
    }
    public let credits: [String: Double]
    public let daily: [String: [String: Double]]
    public let unmapped: [String]
    public let nextChange: Double
    public let start: String
    public let end: String
    public let program: Program?
    public let weightAverage: Double?
    public let lastWorkout: String?
}

public struct WorkoutCompletion: Decodable, Sendable {
    public struct Record: Decodable, Sendable {
        public let ex: String
        public let now: Double
        public let prev: Double
        public let pct: Double
        public let style: SetStyle?
    }
    public let volume: Double
    public let records: [Record]
    public let roles: [String: Double]
    public let volumeChange: Double?
    public let week: Int?
    public let completed: Int?
    public let target: Int?
    public let streak: Int?
}

public protocol TrainingDashboardProviding: Sendable {
    func dashboard(data: TrainingData, now: Date) throws -> TrainingDashboard
    func completion(data: TrainingData, workout: WorkoutSession, now: Date) throws -> WorkoutCompletion
}

public struct SharedTrainingDashboard: TrainingDashboardProviding {
    private struct Input: Encodable { let backup: JSONValue; let now: Double; let id: String? }
    public init() {}
    public func dashboard(data: TrainingData, now: Date = Date()) throws -> TrainingDashboard {
        try calculate("nativeDashboard", data: data, now: now, id: nil, as: TrainingDashboard.self)
    }
    public func completion(data: TrainingData, workout: WorkoutSession, now: Date = Date()) throws -> WorkoutCompletion {
        try calculate("nativeCompletion", data: data, now: now, id: workout.webRecord?["id"].string ?? workout.id.uuidString, as: WorkoutCompletion.self)
    }
    private func calculate<T: Decodable>(_ function: String, data: TrainingData, now: Date, id: String?, as type: T.Type) throws -> T {
        let backup = try JSONDecoder().decode(JSONValue.self, from: BackupService().exportWeb(data))
        let input = try JSONEncoder().encode(Input(backup: backup, now: now.timeIntervalSince1970 * 1000, id: id))
        return try JSONDecoder().decode(type, from: BundledTrainingRules.call(function, input: input))
    }
}
