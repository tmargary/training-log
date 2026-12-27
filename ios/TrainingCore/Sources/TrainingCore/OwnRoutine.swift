import Foundation

/// A workout the user keeps to repeat. Like a planned day it has no weights: they follow from the workouts done until it starts.
public struct OwnRoutine: Codable, Equatable, Identifiable, Sendable, FocusedWorkout {
    /// Tells the user's routines from the generated ones, which have a letter.
    public static let prefix = "own-"

    public let id: String
    public var name: String
    /// Nothing but these groups. Empty means the whole body.
    public var groups: [TrainingPreferences.Priority]
    public var minutes: Int
    public var stretching: Bool?
    public var exercises: [PlannedDay.Exercise]
    /// Seconds since 1970, which order the list.
    public let created: Double

    public init(id: String = prefix + UUID().uuidString.lowercased(), name: String = "", groups: [TrainingPreferences.Priority] = [], minutes: Int,
                exercises: [PlannedDay.Exercise] = [], created: Date = Date()) {
        self.id = id; self.name = name; self.groups = groups; self.minutes = minutes; self.exercises = exercises
        self.created = created.timeIntervalSince1970
    }

    /// Without exercises that no longer exist, and with the ones the user replaced for good.
    public func current(in data: TrainingData, known: Set<String>) -> OwnRoutine {
        let replacements = data.replacements
        var result = self, seen = Set<String>()
        result.exercises = exercises.map { item in
            replacements[item.id].flatMap { known.contains($0) ? item.renamed($0) : nil } ?? item
        }.filter { known.contains($0.id) && seen.insert($0.id).inserted }
        return result
    }
}

public extension TrainingData {
    private static var routineCollection: String { "routines" }

    /// The user's routines, newest first.
    var ownRoutines: [OwnRoutine] {
        records(Self.routineCollection).values.compactMap { record in
            try? JSONDecoder().decode(OwnRoutine.self, from: JSONEncoder().encode(record))
        }.sorted { ($0.created, $0.id) > ($1.created, $1.id) }
    }

    mutating func setRoutine(_ routine: OwnRoutine) throws {
        var routine = routine
        routine.name = routine.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !routine.name.isEmpty, routine.name.count <= 80, !routine.exercises.isEmpty else { throw DataError.invalid("routine") }
        setRecord(try JSONDecoder().decode(JSONValue.self, from: JSONEncoder().encode(routine)), id: routine.id, collection: Self.routineCollection)
    }

    mutating func removeRoutine(_ id: String) { setRecord(nil, id: id, collection: Self.routineCollection) }

    /// Exercises that were merged into another one change in the user's routines and planned days as well.
    internal mutating func renameKept(_ id: String, to target: String) throws {
        func renamed(_ exercises: [PlannedDay.Exercise]) -> [PlannedDay.Exercise] {
            var seen = Set<String>()
            return exercises.map { $0.id == id ? $0.renamed(target) : $0 }.filter { seen.insert($0.id).inserted }
        }
        for var routine in ownRoutines where routine.exercises.contains(where: { $0.id == id }) {
            routine.exercises = renamed(routine.exercises)
            try setRoutine(routine)
        }
        for var day in plannedDays where day.exercises.contains(where: { $0.id == id }) {
            day.exercises = renamed(day.exercises)
            try setPlannedDay(day)
        }
    }

    /// The history without the last week, for choosing exercises that will be repeated for weeks.
    internal func withoutLastWeek(now: Date) -> TrainingData {
        var result = self
        result.workouts.removeAll { $0.status == .active || now.timeIntervalSince($0.startedAt) < 8 * 86_400 }
        for day in result.plannedDays { result.removePlannedDay(day.day) }
        return result
    }
}

public extension WorkoutRoutine {
    var isOwn: Bool { id.hasPrefix(OwnRoutine.prefix) }

    /// The user's routines as they are now, with the weights that suit them.
    static func own(in data: TrainingData, known: Set<String>, now: Date = Date()) -> [WorkoutRoutine] {
        let routines = data.ownRoutines.map { $0.current(in: data, known: known) }
        // All at once: starting the shared rules costs more than using them.
        let weighted = (try? SharedWorkoutPlanner().prescribe(routines.flatMap(\.exercises), data: data, now: now)) ?? []
        var next = weighted[...]
        return routines.map { routine in
            let items = Array(next.prefix(routine.exercises.count))
            next = next.dropFirst(items.count)
            let plan = items.count == routine.exercises.count ? WorkoutPlan(items: items) : PlannedDay(day: "", minutes: routine.minutes, exercises: routine.exercises).plan
            return WorkoutRoutine(id: routine.id, en: routine.name, hy: routine.name, plan: plan)
        }
    }
}
