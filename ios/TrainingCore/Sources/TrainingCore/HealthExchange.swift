import Foundation

/// What Apple Health and the app have to hand each other. The system calls are in the app.
public enum HealthExchange {
    public struct Session: Equatable, Sendable {
        public let id: UUID
        public let start, end: Date
        /// Health keeps the highest version of a record, so an edited workout replaces itself.
        public let version: Int
        public let isStretching: Bool

        public init(id: UUID, start: Date, end: Date, version: Int, isStretching: Bool = false) {
            self.id = id; self.start = start; self.end = end; self.version = version; self.isStretching = isStretching
        }
    }

    /// The finished workouts that Health does not have as they are now, and those it has that are gone.
    /// Workouts from before `since` stay out: another app or a watch may have recorded them already.
    public static func changes(in data: TrainingData, since: Date, sent: [String: Int]) -> (save: [Session], delete: [String]) {
        let finished = data.workouts.filter { $0.status == .completed }
        let save = finished.compactMap { workout -> Session? in
            guard let end = workout.finishedAt, workout.startedAt >= since, end > workout.startedAt else { return nil }
            let version = workout.revision + 1
            return sent[workout.id.uuidString] == version ? nil : Session(id: workout.id, start: workout.startedAt, end: end, version: version, isStretching: workout.isStretching)
        }
        let kept = Set(finished.map(\.id.uuidString))
        return (save.sorted { $0.start < $1.start }, sent.keys.filter { !kept.contains($0) }.sorted())
    }

    /// The weights to store, the day's last one each: for days the app has not had, and for days it took from Health
    /// that have a later weight there since. A weight the user deleted or typed in stays as the user left it.
    public static func newWeights(_ samples: [(date: Date, kg: Double)], in data: TrainingData, taken: Set<String>) -> [String: Double] {
        var days: [String: Double] = [:]
        for sample in samples.sorted(by: { $0.date < $1.date }) where sample.kg > 0 {
            days[MetricService.day(sample.date)] = (sample.kg * 10).rounded() / 10
        }
        return new(days, field: "kg", in: data.records(MetricKind.weights.rawValue), taken: taken)
    }

    /// Hours asleep for each night, counted on the day of waking: from six in the evening to six in the next.
    /// A phone and a watch may both have recorded a night, so overlapping stretches count once.
    public static func nights(_ asleep: [(start: Date, end: Date)]) -> [String: Double] {
        var days: [String: Double] = [:], counted = Date.distantPast
        for stretch in asleep.sorted(by: { $0.start < $1.start }) {
            let added = stretch.end.timeIntervalSince(max(stretch.start, counted))
            guard added > 0 else { continue }
            days[MetricService.day(stretch.end.addingTimeInterval(6 * 3600)), default: 0] += added / 3600
            counted = stretch.end
        }
        return days.mapValues { min(24, ($0 * 10).rounded() / 10) }.filter { $0.value > 0 }
    }

    /// The nights to store: those the app has not had, and those it took from Health that have changed since, as
    /// happens when a watch reports late. A night the user deleted or typed in stays as the user left it.
    public static func newNights(_ nights: [String: Double], in data: TrainingData, taken: Set<String>) -> [String: Double] {
        new(nights, field: "hours", in: data.records(MetricKind.sleep.rawValue), taken: taken)
    }

    private static func new(_ days: [String: Double], field: String, in own: [String: JSONValue], taken: Set<String>) -> [String: Double] {
        days.filter { day, value in
            guard let record = own[day] else { return !taken.contains(day) }
            return record["src"].string == "health" && record[field].number != value
        }
    }
}
