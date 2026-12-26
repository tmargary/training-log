import Foundation

/// Finished sessions of one exercise, newest first, matched across the names older data used for it.
public struct ExerciseHistory: Sendable {
    public struct Session: Identifiable, Equatable, Sendable {
        /// Identifier of the workout.
        public let id: UUID
        public let startedAt: Date
        /// Working sets only: warm-ups, drop sets and unclear imports are left out.
        public let sets: [WorkoutSet]

        /// The heaviest set, or the longest one without a weight.
        public var topSet: WorkoutSet? { sets.max { ($0.weightKg ?? 0, $0.amount ?? 0) < ($1.weightKg ?? 0, $1.amount ?? 0) } }
    }

    private let aliases: [String: String]

    /// The sessions with sets of one style, and only those sets.
    public static func sessions(_ sessions: [Session], of style: SetStyle) -> [Session] {
        sessions.compactMap { session in
            let sets = session.sets.filter { $0.style == style }
            return sets.isEmpty ? nil : Session(id: session.id, startedAt: session.startedAt, sets: sets)
        }
    }

    /// The style to draw a trend of: the latest one with two sessions to compare, or else the latest. Takes sessions latest first.
    public static func trendStyle(of sessions: [Session]) -> SetStyle {
        let used = sessions.flatMap { $0.sets.map(\.style) }
        return used.first { Self.sessions(sessions, of: $0).count > 1 } ?? used.first ?? .standard
    }

    /// The heaviest weight of every session in that style, oldest first.
    public static func heaviestWeights(of sessions: [Session]) -> [Double] {
        Self.sessions(sessions, of: trendStyle(of: sessions)).reversed().compactMap { $0.sets.compactMap(\.weightKg).filter { $0 > 0 }.max() }
    }

    public init(aliases: [String: String] = [:]) { self.aliases = aliases }

    public func sessions(of definition: ExerciseDefinition, in workouts: [WorkoutSession]) -> [Session] {
        let id = canonical(definition.id)
        return workouts.filter { $0.status == .completed }.sorted { $0.startedAt > $1.startedAt }.compactMap { workout in
            let sets = workout.exercises.filter { $0.definition.unit == definition.unit && canonical($0.definition.id) == id }
                .flatMap(\.sets).filter(\.isWorkingSet)
            return sets.isEmpty ? nil : Session(id: workout.id, startedAt: workout.startedAt, sets: sets)
        }
    }

    /// Current identifiers of the exercises with logged sets in the last months, latest first.
    public func recentExercises(in workouts: [WorkoutSession], months: Int = 3, now: Date = Date(), calendar: Calendar = .current) -> [String] {
        guard let start = calendar.date(byAdding: .month, value: -months, to: calendar.startOfDay(for: now)) else { return [] }
        var found = Set<String>()
        return workouts.filter { $0.status == .completed && $0.startedAt >= start }.sorted { $0.startedAt > $1.startedAt }
            .flatMap(\.trainedExercises).map { canonical($0.definition.id) }.filter { found.insert($0).inserted }
    }

    /// The current identifier of an exercise that older records may name differently.
    public func canonical(_ id: String) -> String {
        if id.hasPrefix("custom-") { return id }
        let key = id.lowercased().replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "-", with: " ")
        return aliases[id] ?? aliases[key] ?? id
    }
}
