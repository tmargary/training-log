import Foundation
import JavaScriptCore

public struct WorkoutCheckIn: Codable, Equatable, Sendable {
    public var minutes: Int
    public var energy: String
    public var sore: [String]
    /// Dumbbells are at hand today, whatever the saved equipment says.
    public var dumbbellsToday: Bool
    /// Suggested exercises exchanged for another one: the original's identifier and the chosen one.
    public var swaps: [String: String]
    /// Muscles chosen for this session: put first, instead of the saved priorities.
    public var targets: [String]?
    /// Nothing but the chosen muscles.
    public var onlyTargets: Bool?
    /// Also return every exercise that could be in the plan, for the AI creator to choose from.
    public var pool: Bool?
    /// Stretches instead of strength exercises.
    public var stretching: Bool?
    public init(minutes: Int = 60, energy: String = "normal", sore: [String] = [], dumbbellsToday: Bool = false, swaps: [String: String] = [:]) {
        self.minutes = minutes; self.energy = energy; self.sore = sore; self.dumbbellsToday = dumbbellsToday; self.swaps = swaps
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
    /// The style that the suggested weight belongs to. Nil means standard.
    public let style: SetStyle?
}
public struct WorkoutPlan: Codable, Sendable {
    public struct Deferred: Codable, Sendable { public let id: String; public let reason: String }
    /// An exercise that could be in the plan, ready prescribed.
    public struct Candidate: Codable, Sendable {
        public let exercise: PlannedExercise
        public let roles: [String: Double]
        public let compound: Bool
        /// The kind of movement, such as "push" or "knee".
        public let movement: String
        /// From 0, a beginner's version, to 5, a heavy free lift for the whole body.
        public let difficulty: Int
        public let seconds: Double
    }
    public let items: [PlannedExercise]
    public let minutes: Int
    public let credits: [String: Double]
    public let gaps: [String: Double]
    public let unmapped: [String]
    public let deferred: [Deferred]
    public let unknownEffort: Bool
    /// What each exercise can be exchanged for within the available time.
    public let alternatives: [String: [String]]?
    /// Which suggestion an exchanged exercise stands for.
    public let originals: [String: String]?
    /// Dumbbells would fill a gap that the saved equipment leaves.
    public let offersDumbbells: Bool?
    /// Body weight rises faster than intended for building muscle.
    public let gainsWeightFast: Bool?
    public var candidates: [Candidate]? = nil

    /// Exercises that did not come from the algorithm, with an estimate of their time.
    public init(items: [PlannedExercise]) {
        // Stretches need no warm-up.
        let seconds = Stretching.isStretching(items.map(\.id)) ? Stretching.seconds(items) : items.map { Double($0.sets * ($0.rest + 45)) }.reduce(480, +)
        self.init(items: items, minutes: Int((seconds / 60).rounded()), credits: [:], gaps: [:], unmapped: [], deferred: [], unknownEffort: false,
                  alternatives: nil, originals: nil, offersDumbbells: nil, gainsWeightFast: nil)
    }

    init(items: [PlannedExercise], minutes: Int, credits: [String: Double], gaps: [String: Double], unmapped: [String], deferred: [Deferred],
         unknownEffort: Bool, alternatives: [String: [String]]?, originals: [String: String]?, offersDumbbells: Bool?, gainsWeightFast: Bool?) {
        self.items = items; self.minutes = minutes; self.credits = credits; self.gaps = gaps; self.unmapped = unmapped; self.deferred = deferred
        self.unknownEffort = unknownEffort; self.alternatives = alternatives; self.originals = originals
        self.offersDumbbells = offersDumbbells; self.gainsWeightFast = gainsWeightFast
    }

    func replacing(items: [PlannedExercise], minutes: Int) -> WorkoutPlan {
        WorkoutPlan(items: items, minutes: minutes, credits: credits, gaps: gaps, unmapped: unmapped, deferred: [], unknownEffort: unknownEffort,
                    alternatives: nil, originals: nil, offersDumbbells: offersDumbbells, gainsWeightFast: gainsWeightFast)
    }

    public var sets: Int { items.map(\.sets).reduce(0, +) }

    /// The plan without some exercises. The time shrinks with the sets and rests that are left out.
    public func removing(_ ids: Set<String>) -> WorkoutPlan {
        let kept = items.filter { !ids.contains($0.id) }
        guard kept.count < items.count else { return self }
        func work(_ items: [PlannedExercise]) -> Double { items.map { Double($0.sets * ($0.rest + 45)) }.reduce(0, +) }
        let share = work(kept) / max(1, work(items))
        return WorkoutPlan(items: kept, minutes: Int((Double(minutes) * share).rounded()), credits: credits, gaps: gaps, unmapped: unmapped,
                           deferred: deferred, unknownEffort: unknownEffort, alternatives: alternatives, originals: originals,
                           offersDumbbells: offersDumbbells, gainsWeightFast: gainsWeightFast)
    }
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
        if checkIn.stretching == true { return Stretching.plan(data: data, checkIn: checkIn) }
        let backup = try JSONDecoder().decode(JSONValue.self, from: BackupService().exportWeb(data))
        struct Input: Encodable { let backup: JSONValue; let checkIn: WorkoutCheckIn; let now: Double }
        let input = try JSONEncoder().encode(Input(backup: backup, checkIn: checkIn, now: now.timeIntervalSince1970 * 1000))
        let bytes = try BundledTrainingRules.call("nativePlan", input: input)
        return try JSONDecoder().decode(WorkoutPlan.self, from: bytes)
    }

    /// Exercises planned earlier, with the weights that follow from the history up to now.
    /// Stretches stay as they were planned.
    public func prescribe(_ exercises: [PlannedDay.Exercise], data: TrainingData, now: Date = Date()) throws -> [PlannedExercise] {
        var trained = try prescribeTraining(exercises.filter { !Stretching.isStretch($0.id) }, data: data, now: now)[...]
        return exercises.compactMap {
            Stretching.isStretch($0.id) ? Stretching.item($0.id, sets: $0.sets, low: $0.low, high: $0.high, rest: $0.rest) : trained.popFirst()
        }
    }

    private func prescribeTraining(_ exercises: [PlannedDay.Exercise], data: TrainingData, now: Date) throws -> [PlannedExercise] {
        guard !exercises.isEmpty else { return [] }
        let backup = try JSONDecoder().decode(JSONValue.self, from: BackupService().exportWeb(data))
        struct Input: Encodable { let backup: JSONValue; let items: [PlannedDay.Exercise]; let now: Double }
        let input = try JSONEncoder().encode(Input(backup: backup, items: exercises, now: now.timeIntervalSince1970 * 1000))
        return try JSONDecoder().decode([PlannedExercise].self, from: BundledTrainingRules.call("nativePrescribe", input: input))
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
