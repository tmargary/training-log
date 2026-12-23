import Foundation

public extension Double {
    /// Parses a number typed by the user, accepting a comma or a point as the decimal separator.
    init?(userInput text: String) {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized), value.isFinite else { return nil }
        self = value
    }
}
