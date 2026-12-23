import Foundation

/// Waist divided by height, from the latest waist measurement.
public struct WaistToHeight: Equatable, Sendable {
    /// The web app marks 0.5 as the threshold.
    public static let threshold = 0.5
    public let ratio: Double
    public let waist: Double
    /// Day of the measurement, as `yyyy-MM-dd`.
    public let day: String
}

extension TrainingData {
    public static let heightRange: ClosedRange<Double> = 121...229

    /// The height set on the Progress page, otherwise the one from the former profile page.
    public var heightCm: Double? {
        let settings = records("settings")
        let typed = settings["nativeProfile"]?["height"].string.flatMap { Double($0.trimmingCharacters(in: .whitespaces).prefix { $0.isNumber }) }
        return [settings["heightCm"]?.number, typed].lazy.compactMap { $0 }.first(where: Self.heightRange.contains)
    }

    public var waistToHeight: WaistToHeight? {
        guard let height = heightCm, let latest = latestWaist else { return nil }
        return WaistToHeight(ratio: latest.waist / height, waist: latest.waist, day: latest.day)
    }

    private var latestWaist: (day: String, waist: Double)? {
        records("body").compactMap { day, record in record["waist"].number.flatMap { $0 > 0 ? (day, $0) : nil } }.max { $0.0 < $1.0 }
    }
}
