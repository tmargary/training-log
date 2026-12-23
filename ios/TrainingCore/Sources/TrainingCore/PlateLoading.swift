import Foundation

/// Splits a barbell load into plates for one side of the bar, largest first.
public struct PlateLoading: Equatable, Sendable {
    public static let plates: [Double] = [25, 20, 15, 10, 5, 2.5, 1.25]
    public let bar: Double
    public let perSide: [Double]
    /// Total weight that standard plates cannot make up. Negative when the load is lighter than the bar.
    public let remainder: Double

    public init?(total: Double, bar: Double) {
        guard total > 0, total <= 600, bar > 0 else { return nil }
        self.bar = bar
        var side = (total - bar) / 2
        var loaded: [Double] = []
        for plate in Self.plates {
            while side >= plate - 1e-9 {
                loaded.append(plate)
                side -= plate
            }
        }
        perSide = loaded
        remainder = (side * 2 * 1000).rounded() / 1000
    }

    public var isLighterThanBar: Bool { remainder < 0 }
}
