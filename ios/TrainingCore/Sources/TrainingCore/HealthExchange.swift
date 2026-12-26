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
        let own = data.records(MetricKind.sleep.rawValue)
        return nights.filter { day, hours in
            guard let record = own[day] else { return !taken.contains(day) }
            return record["src"].string == "health" && record["hours"].number != hours
        }
    }

    /// The daily values Health does not have as they are in the app, and the days whose value the app sent and no
    /// longer has. Only what began in the app goes out: what came from Health is there already.
    public static func outgoing(_ kind: MetricKind, field: String, in data: TrainingData, since: Date, sent: [String: Double],
                                taken: Set<String>) -> (save: [String: Double], delete: [String]) {
        let first = MetricService.day(since), records = data.records(kind.rawValue)
        let save = records.compactMap { day, record -> (String, Double)? in
            guard day >= first, !taken.contains(day), record["src"].string != "health",
                  let value = record[field].number, sent[day] != value else { return nil }
            return (day, value)
        }
        return (Dictionary(uniqueKeysWithValues: save), sent.keys.filter { records[$0]?[field].number == nil }.sorted())
    }
}
