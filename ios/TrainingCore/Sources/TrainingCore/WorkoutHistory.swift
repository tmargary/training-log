import Foundation

/// Finished workouts grouped by calendar month, newest first.
public struct WorkoutHistory: Sendable {
    public struct Month: Identifiable, Equatable, Sendable {
        /// First moment of the month.
        public let id: Date
        public let workouts: [WorkoutSession]
    }

    public init() {}

    /// Search covers exercises that were actually trained, plus notes. Skipped exercises do not match.
    public func months(_ sessions: [WorkoutSession], matching query: String = "", calendar: Calendar = .current) -> [Month] {
        let finished = sessions.filter { $0.status == .completed && matches($0, query: query) }
        let groups = Dictionary(grouping: finished) { workout in
            calendar.dateInterval(of: .month, for: workout.startedAt)?.start ?? workout.startedAt
        }
        return groups.map { Month(id: $0.key, workouts: $0.value.sorted { $0.startedAt > $1.startedAt }) }.sorted { $0.id > $1.id }
    }

    /// Finished workouts by the start of their day, newest first within a day.
    public func days(_ sessions: [WorkoutSession], calendar: Calendar = .current) -> [Date: [WorkoutSession]] {
        Dictionary(grouping: sessions.filter { $0.status == .completed }) { calendar.startOfDay(for: $0.startedAt) }
            .mapValues { $0.sorted { $0.startedAt > $1.startedAt } }
    }

    /// The days of a month in rows of seven that begin on Monday. Nil fills the places before the first day.
    public func grid(of month: Date, calendar: Calendar = .current) -> [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: month), let count = calendar.range(of: .day, in: .month, for: month)?.count else { return [] }
        let blanks = (calendar.component(.weekday, from: interval.start) + 5) % 7
        return Array(repeating: nil, count: blanks) + (0..<count).map { calendar.date(byAdding: .day, value: $0, to: interval.start) }
    }

    private func matches(_ workout: WorkoutSession, query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        return workout.trainedExercises.contains { $0.definition.matches(query) }
            || workout.note?.localizedCaseInsensitiveContains(query) == true
    }
}

public extension WorkoutSession {
    /// Exercises with at least one logged set.
    var trainedExercises: [WorkoutExercise] { exercises.filter { $0.sets.contains(where: \.isLogged) } }

    /// Whole minutes between start and finish, or nil while the workout is active.
    var durationMinutes: Int? { finishedAt.map { max(0, Int($0.timeIntervalSince(startedAt) / 60)) } }
}
