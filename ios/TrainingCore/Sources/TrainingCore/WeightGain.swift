import Foundation

/// How a lean person's weight gain is going, against the pace that research suggests for building muscle.
/// The sources are in TRAINING_RESEARCH.md.
public struct WeightGain: Equatable, Sendable {
    public enum Pace: Sendable { case unknown, slow, onTrack, fast }

    /// Average of the last two weeks, or the latest weigh-in.
    public let bodyWeight: Double
    /// Kilograms a week over the last four weeks. Nil until there are enough weigh-ins to tell a trend from a full stomach.
    public let weekly: Double?

    /// 0.25–0.5% of body weight a week. A faster gain mostly adds fat.
    public var target: ClosedRange<Double> { bodyWeight * 0.0025...bodyWeight * 0.005 }
    /// Grams a day: 1.6–2.2 for each kilogram of body weight.
    public var protein: ClosedRange<Int> { Int((bodyWeight * 1.6).rounded())...Int((bodyWeight * 2.2).rounded()) }

    public var pace: Pace {
        guard let weekly else { return .unknown }
        return weekly < target.lowerBound ? .slow : weekly > target.upperBound ? .fast : .onTrack
    }

    private static let fewest = 5, shortest = 14.0

    /// Nil without a weigh-in.
    public init?(data: TrainingData, now: Date = Date()) {
        let points = data.series(.weights, field: "kg").compactMap { point in
            MetricService.date(point.day).map { (age: (now.timeIntervalSince($0) / 86_400).rounded(.down), kg: point.value) }
        }.filter { $0.age >= 0 }
        guard let latest = points.last else { return nil }
        let recent = points.filter { $0.age < 14 }
        bodyWeight = recent.isEmpty ? latest.kg : recent.map(\.kg).reduce(0, +) / Double(recent.count)

        let month = points.filter { $0.age < 28 }
        guard month.count >= Self.fewest, let first = month.first, let last = month.last, first.age - last.age >= Self.shortest else { weekly = nil; return }
        let age = month.map(\.age).reduce(0, +) / Double(month.count), kg = month.map(\.kg).reduce(0, +) / Double(month.count)
        let spread = month.map { ($0.age - age) * ($0.age - age) }.reduce(0, +)
        let slope = month.map { ($0.age - age) * ($0.kg - kg) }.reduce(0, +) / spread
        // Age counts backwards.
        weekly = -slope * 7
    }
}
