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

public enum DataError: Error, Equatable {
    case invalid(String), conflict(String), changedSincePreview, cannotUndo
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
                    if set.needsReview && set.webRecord == nil { throw DataError.invalid("logged set amount") }
                }
            }
        }
    }
}

public struct ImportPlan: Identifiable, Sendable {
    public let id = UUID()
    public let before: TrainingData
    public private(set) var after: TrainingData
    public let addedWorkouts: Int
    public let skippedWorkouts: Int
    public let addedRecords: Int
    /// Recovery only: records that differ from this device, where this device's version was kept.
    public var keptRecords = 0
    /// Recovery only: workouts with differing copies in the file, where the most complete one was chosen.
    public var differingWorkouts = 0
    /// New sets that are kept as written because their values are unclear.
    public var setsNeedingReview = 0
    /// Replacement only: workouts on this device that the file's contents take the place of.
    public var replacedWorkouts: Int?

    init(before: TrainingData, after: TrainingData, addedWorkouts: Int, skippedWorkouts: Int, addedRecords: Int, keptRecords: Int = 0,
         differingWorkouts: Int = 0, setsNeedingReview: Int = 0, replacedWorkouts: Int? = nil) {
        self.before = before; self.after = after
        self.addedWorkouts = addedWorkouts; self.skippedWorkouts = skippedWorkouts; self.addedRecords = addedRecords
        self.keptRecords = keptRecords; self.differingWorkouts = differingWorkouts
        self.setsNeedingReview = setsNeedingReview; self.replacedWorkouts = replacedWorkouts
    }

    /// Workouts that are not on this device yet.
    public var newWorkouts: [WorkoutSession] {
        let known = Set(before.workouts.map(\.id))
        return after.workouts.filter { !known.contains($0.id) }
    }

    /// The same import with exercises recorded under the ones they were matched to.
    public func merging(_ links: [String: ExerciseLink]) throws -> ImportPlan {
        var plan = self
        for (id, link) in links.sorted(by: { $0.key < $1.key }) { try plan.after.merge(id, into: link) }
        return plan
    }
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
