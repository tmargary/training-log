import Foundation

/// How a set was done when that changes its weight. Weights, records and trends only compare sets of one style.
public enum SetStyle: String, Codable, CaseIterable, Sendable {
    case standard, wide, narrow
    /// One arm or leg at a time.
    case single

    /// Styles to choose from. Timed sets have none, and exercises counted per side are always one-sided.
    public static func options(for unit: ExerciseUnit) -> [SetStyle] {
        switch unit {
        case .s: []
        case .side: [.standard, .wide, .narrow]
        default: allCases
        }
    }

    public func name(_ language: TrainingLanguage) -> String {
        switch self {
        case .standard: language.text("Standard", "Սովորական")
        case .wide: language.text("Wide", "Լայն")
        case .narrow: language.text("Narrow", "Նեղ")
        case .single: language.text("One side", "Մեկ կողմով")
        }
    }

    /// Whether a weight of the other style is a sensible start. One arm or leg lifts far less than two.
    func isComparable(to other: SetStyle) -> Bool { (self == .single) == (other == .single) }
}
