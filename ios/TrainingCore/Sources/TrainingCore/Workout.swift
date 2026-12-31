import Foundation

public enum TrainingLanguage: String, Codable, CaseIterable, Sendable {
    case en, hy

    public func text(_ english: String, _ armenian: String) -> String {
        self == .hy ? armenian : english
    }
}

public enum ExerciseUnit: String, Codable, Sendable {
    case reps, side, s, m

    public var needsWeight: Bool { self != .s }
    public var wholeNumber: Bool { self != .m }

    public func label(_ language: TrainingLanguage) -> String {
        switch self {
        case .reps: language.text("Reps", "Կրկնություններ")
        case .side: language.text("Reps per side", "Կրկնություններ յուրաքանչյուր կողմի համար")
        case .s: language.text("Seconds", "Վայրկյան")
        case .m: language.text("Meters", "Մետր")
        }
    }
}

public struct ExerciseDefinition: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let en: String
    public let hy: String
    public let unit: ExerciseUnit

    public init(id: String, en: String, hy: String, unit: ExerciseUnit) {
        self.id = id
        self.en = en
        self.hy = hy
        self.unit = unit
    }

    public func name(_ language: TrainingLanguage) -> String { language.text(en, hy) }
    public func matches(_ query: String) -> Bool {
        let fields = (id + " " + en + " " + hy).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return query.split(whereSeparator: \.isWhitespace).allSatisfy {
            fields.contains($0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current))
        }
    }
}

public enum WorkoutError: Error, LocalizedError, Equatable {
    case finished, missingExercise, missingSet, invalidWeight, invalidAmount, invalidRIR, invalidLevel, emptyWorkout, activeWorkoutExists, duplicateRecord, invalidGrouping, invalidDrop, notFinished, futureDate
}

public struct WorkoutSet: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public private(set) var weightKg: Double?
    public private(set) var amount: Double?
    public private(set) var rir: Int?
    public internal(set) var loggedAt: Date?
    public internal(set) var webRecord: JSONValue?

    public init(id: UUID = UUID()) { self.id = id }
    static func drop() -> WorkoutSet {
        var set = WorkoutSet()
        set.webRecord = .object(["drop": .bool(true)])
        return set
    }
    public var isLogged: Bool { loggedAt != nil }
    /// An imported set that was done, but whose repetitions or time could not be read from the original note.
    public var needsReview: Bool { isLogged && amount == nil }
    /// The text the set was imported from, such as `5–6x20kg`.
    public var originalEntry: String? { webRecord?["source"]["Original entry"].string }
    /// Weight times repetitions for logged working sets, zero otherwise.
    var volume: Double {
        guard isLogged, !isWarmup, let weightKg, let amount else { return 0 }
        return weightKg * amount
    }
    public var isDrop: Bool { webRecord?["drop"].bool == true }
    /// Kept in the record, so backups carry it and the web app ignores it.
    public internal(set) var style: SetStyle {
        get { webRecord?["style"].string.flatMap(SetStyle.init(rawValue:)) ?? .standard }
        set {
            var record = webRecord?.object ?? [:]
            record["style"] = newValue == .standard ? nil : .string(newValue.rawValue)
            webRecord = record.isEmpty ? nil : .object(record)
        }
    }
    /// What a cardio machine was set to. Kept like the style. Its exercise says whether it is a level, an incline or a speed.
    public internal(set) var level: Double? {
        get { webRecord?["level"].number }
        set {
            var record = webRecord?.object ?? [:]
            record["level"] = newValue.map(JSONValue.numeric)
            webRecord = record.isEmpty ? nil : .object(record)
        }
    }
    /// Counts for progress: finished and readable, not a warm-up or drop set.
    var isWorkingSet: Bool { isLogged && !needsReview && !isDrop && !isWarmup }
    public var isWarmup: Bool {
        guard let record = webRecord else { return false }
        if ["warmup", "warmUp", "isWarmup"].contains(where: { record[$0].bool == true }) { return true }
        return [record["type"], record["kind"], record["setType"], record["source"]["Set Type"], record["source"]["Set type"]].contains {
            guard let type = $0.string?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() else { return false }
            return ["warmup", "warm-up", "warm up"].contains(type)
        }
    }

    mutating func followWeight(style: SetStyle) {
        if !isLogged, !isWarmup, self.style == style { weightKg = nil }
    }

    /// A level of zero stands for none, as machines count from one.
    mutating func log(weightKg: Double?, amount: Double, rir: Int?, style: SetStyle, level: Double?, unit: ExerciseUnit, at: Date) throws {
        if unit.needsWeight {
            guard let weightKg, weightKg.isFinite, weightKg >= 0, weightKg <= 10_000 else {
                throw WorkoutError.invalidWeight
            }
        }
        guard amount.isFinite, amount > 0, amount <= 86_400,
              !unit.wholeNumber || amount.rounded() == amount else { throw WorkoutError.invalidAmount }
        if let rir, !(0...4).contains(rir) { throw WorkoutError.invalidRIR }
        if let level, !CardioLevel.range.contains(level) { throw WorkoutError.invalidLevel }
        self.weightKg = unit.needsWeight ? weightKg : nil
        self.amount = amount
        self.rir = rir
        self.style = style
        self.level = level == 0 ? nil : level
        self.loggedAt = at
    }

    /// Waits again. The values stay, so logging it again starts from them, but the old time must not return with a backup.
    mutating func undoLog() {
        loggedAt = nil
        guard var record = webRecord?.object else { return }
        record["at"] = nil
        record["done"] = nil
        webRecord = record.isEmpty ? nil : .object(record)
    }
}

public struct WorkoutExercise: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public internal(set) var definition: ExerciseDefinition
    public internal(set) var sets: [WorkoutSet]
    public internal(set) var webRecord: JSONValue?
    public internal(set) var prescription: PlannedExercise?
    public fileprivate(set) var note: String?
    public fileprivate(set) var groupID: String? {
        get { webRecord?["g"].string }
        set { setField("g", newValue.map(JSONValue.string)) }
    }
    public static let restRange = 15...600
    /// Rest in seconds chosen for this workout instead of the prescribed one, in the web app's `restSeconds` field.
    public fileprivate(set) var restSeconds: Int? {
        get { webRecord?["restSeconds"].number.map { Int($0) }.flatMap { Self.restRange.contains($0) ? $0 : nil } }
        set { setField("restSeconds", newValue.map { .number(Decimal($0)) }) }
    }

    private mutating func setField(_ key: String, _ value: JSONValue?) {
        var record = webRecord?.object ?? [:]
        record[key] = value
        webRecord = record.isEmpty ? nil : .object(record)
    }

    public init(id: UUID = UUID(), definition: ExerciseDefinition, prescription: PlannedExercise? = nil) {
        self.id = id
        self.definition = definition
        self.sets = [WorkoutSet()]
        self.prescription = prescription
    }

    public var isRepetitionBased: Bool { [.reps, .side].contains(definition.unit) }
    public var canAddDropSet: Bool { isRepetitionBased && sets.contains { !$0.isDrop } }

    /// Working sets stay ahead of drop sets, which always follow at the end.
    mutating func insert(_ set: WorkoutSet) {
        let position = set.isDrop ? sets.count : sets.firstIndex(where: \.isDrop) ?? sets.count
        sets.insert(set, at: position)
    }
}

public struct WorkoutSession: Codable, Equatable, Identifiable, Sendable {
    public enum Status: String, Codable, Sendable { case active, completed }
    public let id: UUID
    public internal(set) var startedAt: Date
    public let routineID: String?
    public internal(set) var finishedAt: Date?
    public private(set) var updatedAt: Date
    public internal(set) var exercises: [WorkoutExercise]
    public private(set) var revision: Int
    public private(set) var note: String?
    /// Original web record is retained for exact identifiers, timestamps and extension fields.
    public internal(set) var webRecord: JSONValue?

    public init(id: UUID = UUID(), startedAt: Date = Date(), routineID: String? = nil) {
        self.id = id
        self.startedAt = startedAt
        self.routineID = routineID
        updatedAt = startedAt
        revision = 0
        exercises = []
    }

    public var status: Status { finishedAt == nil ? .active : .completed }
    public var loggedSets: Int { exercises.reduce(0) { $0 + $1.sets.filter(\.isLogged).count } }
    public var totalSets: Int { exercises.reduce(0) { $0 + $1.sets.count } }

    mutating func change(at: Date) {
        revision += 1
        updatedAt = max(updatedAt, at)
    }

    /// Applies several edits as one revision, because storage accepts one revision at a time. An error leaves the workout unchanged.
    public mutating func combine(_ edits: (inout WorkoutSession) throws -> Void) rethrows {
        var edited = self
        try edits(&edited)
        edited.revision = min(edited.revision, revision + 1)
        self = edited
    }

    func exerciseIndex(_ id: UUID) throws -> Int {
        guard let index = exercises.firstIndex(where: { $0.id == id }) else { throw WorkoutError.missingExercise }
        return index
    }

    public mutating func addExercise(_ definition: ExerciseDefinition, prescription: PlannedExercise? = nil, at: Date = Date()) throws {
        guard status == .active else { throw WorkoutError.finished }
        exercises.append(WorkoutExercise(definition: definition, prescription: prescription))
        change(at: at)
    }

    public mutating func addSet(to exerciseID: UUID, at: Date = Date()) throws {
        guard status == .active else { throw WorkoutError.finished }
        let index = try exerciseIndex(exerciseID)
        exercises[index].insert(WorkoutSet())
        change(at: at)
    }

    public mutating func addDropSet(to exerciseID: UUID, at: Date = Date()) throws {
        guard status == .active else { throw WorkoutError.finished }
        let index = try exerciseIndex(exerciseID)
        guard exercises[index].canAddDropSet else { throw WorkoutError.invalidDrop }
        exercises[index].insert(.drop())
        change(at: at)
    }

    /// Replaces an exercise and returns the identifier of the new one. Logged sets stay with the old exercise,
    /// and the new one follows it with the sets that were left.
    @discardableResult
    public mutating func replaceExercise(_ id: UUID, with definition: ExerciseDefinition, at: Date = Date()) throws -> UUID {
        guard status == .active else { throw WorkoutError.finished }
        let index = try exerciseIndex(id)
        let old = exercises[index]
        var replacement = WorkoutExercise(definition: definition)
        replacement.sets = (0..<max(1, old.sets.filter { !$0.isDrop && !$0.isLogged }.count)).map { _ in WorkoutSet() }
        if old.sets.contains(where: \.isLogged) {
            exercises[index].sets.removeAll { !$0.isLogged }
            let last = old.groupID.flatMap { group in exercises.lastIndex { $0.groupID == group } } ?? index
            exercises.insert(replacement, at: last + 1)
        } else {
            replacement.groupID = old.groupID
            exercises[index] = replacement
        }
        change(at: at)
        return replacement.id
    }

    /// Sets the rest of an exercise. A superset rests once per round, so its members share the time.
    public mutating func setRest(_ seconds: Int, for exerciseID: UUID, at: Date = Date()) throws {
        guard status == .active else { throw WorkoutError.finished }
        guard WorkoutExercise.restRange.contains(seconds) else { throw DataError.invalid("rest (15–600 seconds)") }
        let index = try exerciseIndex(exerciseID), group = exercises[index].groupID
        for member in exercises.indices where member == index || (group != nil && exercises[member].groupID == group) { exercises[member].restSeconds = seconds }
        change(at: at)
    }

    /// Corrects which exercise was done. All its sets move to the other one, in this workout only.
    public mutating func changeExercise(_ id: UUID, to link: ExerciseLink, at: Date = Date()) throws {
        let index = try exerciseIndex(id)
        try exercises[index].become(link)
        exercises[index].prescription = nil
        change(at: at)
    }

    /// Puts the exercises in the given order. Supersets whose members are no longer together are split.
    public mutating func arrangeExercises(_ order: [UUID], at: Date = Date()) throws {
        guard order.count == exercises.count, Set(order) == Set(exercises.map(\.id)) else { throw WorkoutError.missingExercise }
        exercises = try order.map { exercises[try exerciseIndex($0)] }
        clearSplitGroups()
        change(at: at)
    }

    public mutating func groupWithNext(_ id: UUID, at: Date = Date()) throws {
        guard status == .active else { throw WorkoutError.finished }
        guard let index = exercises.firstIndex(where: { $0.id == id }), exercises.indices.contains(index + 1) else { throw WorkoutError.missingExercise }
        guard exercises[index].groupID == nil, exercises[index + 1].groupID == nil else { throw WorkoutError.invalidGrouping }
        let group = UUID().uuidString
        exercises[index].groupID = group
        exercises[index + 1].groupID = group
        change(at: at)
    }

    public mutating func ungroup(_ id: UUID, at: Date = Date()) throws {
        guard status == .active else { throw WorkoutError.finished }
        guard let exercise = exercises.first(where: { $0.id == id }), let group = exercise.groupID else { throw WorkoutError.missingExercise }
        for index in exercises.indices where exercises[index].groupID == group { exercises[index].groupID = nil }
        change(at: at)
    }

    public mutating func logSet(exerciseID: UUID, setID: UUID, weightKg: Double?, amount: Double, rir: Int?, style: SetStyle = .standard, level: Double? = nil, at: Date = Date()) throws {
        guard status == .active else { throw WorkoutError.finished }
        let index = try exerciseIndex(exerciseID)
        guard let setIndex = exercises[index].sets.firstIndex(where: { $0.id == setID }) else { throw WorkoutError.missingSet }
        let unit = exercises[index].definition.unit
        let before = exercises[index].sets[setIndex].weightKg
        try exercises[index].sets[setIndex].log(weightKg: weightKg, amount: amount, rir: rir, style: style, level: level, unit: unit, at: at)
        if before != weightKg { followWeight(of: setIndex, in: index) }
        change(at: at)
    }

    /// Waiting sets after one whose weight changed give up their own, so they take the new weight.
    private mutating func followWeight(of set: Int, in exercise: Int) {
        let style = exercises[exercise].sets[set].style
        for later in exercises[exercise].sets.indices.dropFirst(set + 1) { exercises[exercise].sets[later].followWeight(style: style) }
    }

    /// Turns a logged set of the running workout back into a waiting one with the same values.
    public mutating func undoSet(exerciseID: UUID, setID: UUID, at: Date = Date()) throws {
        guard status == .active else { throw WorkoutError.finished }
        let index = try exerciseIndex(exerciseID)
        guard let setIndex = exercises[index].sets.firstIndex(where: { $0.id == setID }), exercises[index].sets[setIndex].isLogged else { throw WorkoutError.missingSet }
        exercises[index].sets[setIndex].undoLog()
        change(at: at)
    }

    public mutating func finish(at: Date = Date()) throws {
        guard status == .active else { throw WorkoutError.finished }
        guard loggedSets > 0 else { throw WorkoutError.emptyWorkout }
        finishedAt = max(startedAt, at)
        change(at: at)
    }

    /// Without a style, the set keeps the one it has. Without a level, it has none.
    public mutating func editSet(exerciseID: UUID, setID: UUID, weightKg: Double?, amount: Double, rir: Int?, style: SetStyle? = nil, level: Double? = nil, at: Date = Date()) throws {
        let e = try exerciseIndex(exerciseID)
        guard let s = exercises[e].sets.firstIndex(where: { $0.id == setID }) else { throw WorkoutError.missingSet }
        let loggedAt = exercises[e].sets[s].loggedAt ?? at, before = exercises[e].sets[s].weightKg
        try exercises[e].sets[s].log(weightKg: weightKg, amount: amount, rir: rir, style: style ?? exercises[e].sets[s].style, level: level, unit: exercises[e].definition.unit, at: loggedAt)
        if status == .active, before != weightKg { followWeight(of: s, in: e) }
        change(at: at)
    }

    /// Adds a logged copy right after the original and returns its identifier. In a finished workout the
    /// copy keeps the original's time, so history stays on the right day.
    @discardableResult
    public mutating func duplicateSet(exerciseID: UUID, setID: UUID, at: Date = Date()) throws -> UUID {
        let e = try exerciseIndex(exerciseID)
        guard let s = exercises[e].sets.firstIndex(where: { $0.id == setID }) else { throw WorkoutError.missingSet }
        let original = exercises[e].sets[s]
        guard let amount = original.amount, let loggedAt = original.loggedAt else { throw WorkoutError.missingSet }
        var copy = original.isDrop ? WorkoutSet.drop() : WorkoutSet()
        if original.isWarmup { copy.webRecord = .object(["warmup": .bool(true)]) }
        try copy.log(weightKg: original.weightKg, amount: amount, rir: original.rir, style: original.style, level: original.level, unit: exercises[e].definition.unit, at: status == .active ? at : loggedAt)
        exercises[e].sets.insert(copy, at: s + 1)
        change(at: at)
        return copy.id
    }

    public mutating func removeSet(exerciseID: UUID, setID: UUID, at: Date = Date()) throws {
        let e = try exerciseIndex(exerciseID)
        guard let s = exercises[e].sets.firstIndex(where: { $0.id == setID }) else { throw WorkoutError.missingSet }
        guard status == .active || !exercises[e].sets[s].isLogged || loggedSets > 1 else { throw WorkoutError.emptyWorkout }
        exercises[e].sets.remove(at: s)
        change(at: at)
    }

    public mutating func removeExercise(_ id: UUID, at: Date = Date()) throws {
        let e = try exerciseIndex(id)
        guard status == .active || loggedSets > exercises[e].sets.filter(\.isLogged).count else { throw WorkoutError.emptyWorkout }
        exercises.remove(at: e)
        clearSplitGroups()
        change(at: at)
    }

    public mutating func moveExercise(_ id: UUID, by offset: Int, at: Date = Date()) throws {
        guard let old = exercises.firstIndex(where: { $0.id == id }), exercises.indices.contains(old + offset) else { throw WorkoutError.missingExercise }
        exercises.swapAt(old, old + offset)
        clearSplitGroups()
        change(at: at)
    }

    /// Moves an exercise to the place of another one.
    public mutating func moveExercise(_ id: UUID, to target: UUID, at: Date = Date()) throws {
        let destination = try exerciseIndex(target)
        exercises.insert(exercises.remove(at: try exerciseIndex(id)), at: destination)
        clearSplitGroups()
        change(at: at)
    }

    private mutating func clearSplitGroups() {
        for index in exercises.indices {
            guard let group = exercises[index].groupID else { continue }
            let members = exercises.indices.filter { exercises[$0].groupID == group }
            if members.count < 2 || members.last! - members.first! + 1 != members.count {
                for member in members { exercises[member].groupID = nil }
            }
        }
    }

    public mutating func updateNote(_ value: String, exerciseID: UUID? = nil, at: Date = Date()) throws {
        guard value.count <= 4000 else { throw DataError.invalid("notes (maximum 4000 characters)") }
        if let exerciseID {
            let index = try exerciseIndex(exerciseID)
            exercises[index].note = value
        } else { note = value }
        change(at: at)
    }

    init(id: UUID = UUID(), startedAt: Date, finishedAt: Date?, updatedAt: Date, exercises: [WorkoutExercise], webRecord: JSONValue) {
        self.id = id; self.startedAt = startedAt; self.finishedAt = finishedAt
        self.updatedAt = updatedAt; self.exercises = exercises; self.revision = 0; self.webRecord = webRecord
        self.note = webRecord["note"].string
        self.routineID = webRecord["day"].string
    }
}

extension WorkoutSet {
    init(weight: Double?, amount: Double?, rir: Int?, loggedAt: Date?, webRecord: JSONValue? = nil) {
        id = UUID(); weightKg = weight; self.amount = amount; self.rir = rir; self.loggedAt = loggedAt
        self.webRecord = webRecord
    }
}

extension WorkoutExercise {
    init(definition: ExerciseDefinition, sets: [WorkoutSet], webRecord: JSONValue? = nil) {
        id = UUID(); self.definition = definition; self.sets = sets
        self.webRecord = webRecord
        self.prescription = nil
        self.note = webRecord?["sessionNote"].string
    }
}

public struct WorkoutSummary: Equatable, Sendable {
    public let completed: Int
    public let loggedSets: Int

    public init(sessions: [WorkoutSession], now: Date = Date()) {
        let cutoff = now.addingTimeInterval(-7 * 24 * 60 * 60)
        let recent = sessions.filter { session in
            guard let end = session.finishedAt else { return false }
            return end >= cutoff && end <= now
        }
        completed = recent.count
        loggedSets = recent.reduce(0) { $0 + $1.loggedSets }
    }
}
