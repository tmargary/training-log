import Foundation
import JavaScriptCore

public struct WorkoutCheckIn: Codable, Equatable, Sendable {
    public var minutes: Int
    public var energy: String
    public var sore: [String]
    public init(minutes: Int = 60, energy: String = "normal", sore: [String] = []) {
        self.minutes = minutes; self.energy = energy; self.sore = sore
    }
}
public struct PlannedExercise: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let sets: Int
    public let low: Double
    public let high: Double
    public let rir: Int?
    public let rest: Int
    public let load: Double?
    public let amount: Double
    public let amounts: [Double]?
    public let reason: String
}
public struct WorkoutPlan: Codable, Sendable {
    public struct Deferred: Codable, Sendable { public let id: String; public let reason: String }
    public let items: [PlannedExercise]
    public let minutes: Int
    public let credits: [String: Double]
    public let gaps: [String: Double]
    public let unmapped: [String]
    public let deferred: [Deferred]
    public let unknownEffort: Bool
}

public protocol WorkoutPlanning: Sendable {
    func plan(data: TrainingData, checkIn: WorkoutCheckIn, now: Date) throws -> WorkoutPlan
}

/// Executes only bundled, generated rules. No browser, remote scripts, storage or UI dependencies.
/// This adapter can be replaced by a Swift implementation without changing callers.
public struct SharedWorkoutPlanner: WorkoutPlanning {
    public init() {}
    public func plan(data: TrainingData, checkIn: WorkoutCheckIn, now: Date = Date()) throws -> WorkoutPlan {
        guard (10...180).contains(checkIn.minutes) else { throw DataError.invalid("available time (10–180 minutes)") }
        let backup = try JSONDecoder().decode(JSONValue.self, from: BackupService().exportWeb(data))
        struct Input: Encodable { let backup: JSONValue; let checkIn: WorkoutCheckIn; let now: Double }
        let input = try JSONEncoder().encode(Input(backup: backup, checkIn: checkIn, now: now.timeIntervalSince1970 * 1000))
        let bytes = try BundledTrainingRules.call("nativePlan", input: input)
        return try JSONDecoder().decode(WorkoutPlan.self, from: bytes)
    }
}

enum BundledTrainingRules {
    static func call(_ function: String, input: Data) throws -> Data {
        guard let url = Bundle.module.url(forResource: "TrainingRules", withExtension: "js"), let context = JSContext() else { throw DataError.invalid("training rules") }
        context.evaluateScript(try String(contentsOf: url, encoding: .utf8))
        guard context.exception == nil else { throw DataError.invalid("training rules initialization") }
        let result = context.objectForKeyedSubscript(function)?.call(withArguments: [String(decoding: input, as: UTF8.self)])
        guard context.exception == nil, let json = result?.toString(), let bytes = json.data(using: .utf8) else { throw DataError.invalid("training calculation") }
        return bytes
    }
}
