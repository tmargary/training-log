import Foundation

/// How much of a history a chart shows, counted back from today.
public enum ChartPeriod: String, CaseIterable, Sendable {
    case threeMonths, sixMonths, year, all

    private var months: Int? {
        switch self {
        case .threeMonths: 3
        case .sixMonths: 6
        case .year: 12
        case .all: nil
        }
    }

    /// Whether a day written as `yyyy-MM-dd` falls inside the period.
    public func includes(_ day: String, now: Date = Date()) -> Bool {
        guard let months, let first = Calendar.current.date(byAdding: .month, value: -months, to: now) else { return true }
        return day >= MetricService.day(first)
    }
}
