import Foundation

/// Lossless JSON values at the import boundary. Unknown fields stay in the archive.
public enum JSONValue: Codable, Equatable, Sendable {
    case object([String: JSONValue]), array([JSONValue]), string(String), number(Decimal), bool(Bool), null

    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let v = try? c.decode(Bool.self) { self = .bool(v) }
        else if let v = try? c.decode(Decimal.self) { self = .number(v) }
        else if let v = try? c.decode(String.self) { self = .string(v) }
        else if let v = try? c.decode([JSONValue].self) { self = .array(v) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .object(let v): try c.encode(v)
        case .array(let v): try c.encode(v)
        case .string(let v): try c.encode(v)
        case .number(let v): try c.encode(v)
        case .bool(let v): try c.encode(v)
        case .null: try c.encodeNil()
        }
    }
    public var object: [String: JSONValue]? { if case .object(let v) = self { return v }; return nil }
    public var array: [JSONValue]? { if case .array(let v) = self { return v }; return nil }
    public var string: String? { if case .string(let v) = self { return v }; return nil }
    public var number: Double? { if case .number(let v) = self { return NSDecimalNumber(decimal: v).doubleValue }; return nil }
    public var bool: Bool? { if case .bool(let v) = self { return v }; return nil }
    public subscript(_ key: String) -> JSONValue { object?[key] ?? .null }
    public static func numeric(_ value: Double) -> JSONValue { .number(Decimal(value)) }
}

public enum DataError: LocalizedError, Equatable {
    case invalid(String), conflict(String), changedSincePreview, cannotUndo
    public var errorDescription: String? {
        switch self {
        case .invalid(let path): "Invalid or unsupported data at \(path). Nothing was imported."
        case .conflict(let path): "Different data already exists at \(path). Nothing was overwritten."
        case .changedSincePreview: "Data changed since the preview. Please preview the file again."
        case .cannotUndo: "Data changed after this import. Export a backup before making further changes."
        }
    }
}

public struct TrainingData: Codable, Equatable, Sendable {
    public var workouts: [WorkoutSession]
    public var collections: [String: JSONValue]
    /// Original bytes are included in native exports, in addition to editable projections.
    public var sourceFiles: [Data]
    public init(workouts: [WorkoutSession] = [], collections: [String: JSONValue] = [:], sourceFiles: [Data] = []) {
        self.workouts = workouts; self.collections = collections; self.sourceFiles = sourceFiles
    }
    public func records(_ collection: String) -> [String: JSONValue] { collections[collection]?.object ?? [:] }
    public mutating func setRecord(_ record: JSONValue?, id: String, collection: String) {
        var values = records(collection); values[id] = record; collections[collection] = .object(values)
    }
    public func validate() throws {
        guard Set(workouts.map(\.id)).count == workouts.count,
              workouts.filter({ $0.status == .active }).count <= 1 else { throw DataError.invalid("workouts") }
        let webIDs = workouts.compactMap { $0.webRecord?["id"].string }
        guard Set(webIDs).count == webIDs.count else { throw DataError.invalid("workout identifiers") }
        for workout in workouts {
            guard workout.revision >= 0, workout.startedAt.timeIntervalSince1970.isFinite,
                  workout.updatedAt.timeIntervalSince1970.isFinite,
                  Set(workout.exercises.map(\.id)).count == workout.exercises.count else { throw DataError.invalid("workout") }
            if let end = workout.finishedAt, !end.timeIntervalSince1970.isFinite || end < workout.startedAt { throw DataError.invalid("finishedAt") }
            for exercise in workout.exercises {
                guard !exercise.definition.id.isEmpty, Set(exercise.sets.map(\.id)).count == exercise.sets.count else { throw DataError.invalid("exercise") }
                for set in exercise.sets {
                    if let weight = set.weightKg, !weight.isFinite || weight < 0 { throw DataError.invalid("weight") }
                    if let amount = set.amount, !amount.isFinite || amount < 0 { throw DataError.invalid("amount") }
                    if let rir = set.rir, rir < 0 { throw DataError.invalid("RIR") }
                    if set.isLogged && set.amount == nil { throw DataError.invalid("logged set amount") }
                }
            }
        }
    }
}

public struct ImportPlan: Identifiable, Sendable {
    public let id = UUID()
    public let before: TrainingData
    public let after: TrainingData
    public let addedWorkouts: Int
    public let skippedWorkouts: Int
    public let addedRecords: Int
}

public struct ImportCheckpoint: Codable, Sendable {
    public let before: TrainingData
    public let after: TrainingData
    public init(before: TrainingData, after: TrainingData) { self.before = before; self.after = after }
    public func restored(replacing current: TrainingData) throws -> TrainingData {
        guard current == after else { throw DataError.cannotUndo }
        return before
    }
}

@MainActor
public protocol TrainingDataRepository: WorkoutRepository {
    func loadData() throws -> TrainingData
    func commit(_ data: TrainingData, replacing expected: TrainingData, isImport: Bool) throws
    func undoImport() throws -> TrainingData
}
