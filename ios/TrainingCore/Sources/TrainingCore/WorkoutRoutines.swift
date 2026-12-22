import Foundation

public struct WorkoutRoutine: Codable, Identifiable, Sendable {
    public let id: String
    public let en: String
    public let hy: String
    public let plan: WorkoutPlan
    public func name(_ language: TrainingLanguage) -> String { language.text(en, hy) }
}

public protocol WorkoutRoutineProviding: Sendable {
    func routines(data: TrainingData, now: Date) throws -> [WorkoutRoutine]
}

/// Profile-based routines share the web library's layout and progression rules.
/// The native logger currently executes these as straight sets.
public struct SharedWorkoutRoutines: WorkoutRoutineProviding {
    public init() {}
    public func routines(data: TrainingData, now: Date = Date()) throws -> [WorkoutRoutine] {
        let backup = try JSONDecoder().decode(JSONValue.self, from: BackupService().exportWeb(data))
        struct Input: Encodable { let backup: JSONValue; let now: Double }
        let input = try JSONEncoder().encode(Input(backup: backup, now: now.timeIntervalSince1970 * 1000))
        return try JSONDecoder().decode([WorkoutRoutine].self, from: BundledTrainingRules.call("nativeRoutines", input: input))
    }
}
