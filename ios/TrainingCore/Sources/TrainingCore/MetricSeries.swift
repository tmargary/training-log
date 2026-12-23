import Foundation

public struct MetricPoint: Equatable, Sendable, Identifiable {
    public var id: String { day }
    public let day: String
    public let value: Double

    public init(day: String, value: Double) {
        self.day = day
        self.value = value
    }
}

public extension TrainingData {
    /// Recorded values of one measurement, oldest first.
    func series(_ kind: MetricKind, field: String) -> [MetricPoint] {
        records(kind.rawValue).compactMap { day, record in
            record[field].number.map { MetricPoint(day: day, value: $0) }
        }.sorted { $0.day < $1.day }
    }

    func isManualDeload(week: Int) -> Bool { manualDeloads.contains(week) }

    mutating func setManualDeload(_ enabled: Bool, week: Int) throws {
        guard week >= 1 else { throw DataError.invalid("program week") }
        var weeks = manualDeloads
        if enabled { weeks.insert(week) } else { weeks.remove(week) }
        setRecord(.array(weeks.sorted().map { .number(Decimal($0)) }), id: "manualDeloads", collection: "settings")
    }

    private var manualDeloads: Set<Int> {
        Set((records("settings")["manualDeloads"]?.array ?? []).compactMap { $0.number.map { Int($0) } })
    }
}
