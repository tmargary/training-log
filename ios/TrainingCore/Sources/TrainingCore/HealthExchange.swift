import Foundation

/// What Apple Health and the app have to hand each other. The system calls are in the app.
public enum HealthExchange {
    public struct Session: Equatable, Sendable {
        public let id: UUID
        public let start, end: Date
        /// Health keeps the highest version of a record, so an edited workout replaces itself.
        public let version: Int

        public init(id: UUID, start: Date, end: Date, version: Int) {
            self.id = id; self.start = start; self.end = end; self.version = version
        }
    }

    /// The finished workouts that Health does not have as they are now, and those it has that are gone.
    /// Workouts from before `since` stay out: another app or a watch may have recorded them already.
    public static func changes(in data: TrainingData, since: Date, sent: [String: Int]) -> (save: [Session], delete: [String]) {
        let finished = data.workouts.filter { $0.status == .completed }
        let save = finished.compactMap { workout -> Session? in
            guard let end = workout.finishedAt, workout.startedAt >= since, end > workout.startedAt else { return nil }
            let version = workout.revision + 1
            return sent[workout.id.uuidString] == version ? nil : Session(id: workout.id, start: workout.startedAt, end: end, version: version)
        }
        let kept = Set(finished.map(\.id.uuidString))
        return (save.sorted { $0.start < $1.start }, sent.keys.filter { !kept.contains($0) }.sorted())
    }

    /// The weights from Health for days that have none in the app: the day's last one. A day is taken over once,
    /// so a weight the user deletes does not come back.
    public static func newWeights(_ samples: [(date: Date, kg: Double)], in data: TrainingData, taken: Set<String>) -> [String: Double] {
        var days: [String: Double] = [:]
        let own = data.records(MetricKind.weights.rawValue)
        for sample in samples.sorted(by: { $0.date < $1.date }) {
            let day = MetricService.day(sample.date)
            if own[day] == nil, !taken.contains(day), sample.kg > 0 { days[day] = (sample.kg * 10).rounded() / 10 }
        }
        return days
    }
}
