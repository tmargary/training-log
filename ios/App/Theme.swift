import SwiftUI
import UIKit

/// Colours that keep readable contrast in both appearances. Use the system `.mint` and `.orange` only for
/// charts and large graphics, never behind or as text.
extension Color {
    static let brand = adaptive(light: UIColor(red: 0, green: 0.45, blue: 0.42, alpha: 1), dark: .systemMint)
    static let caution = adaptive(light: UIColor(red: 0.62, green: 0.30, blue: 0, alpha: 1), dark: .systemOrange)
    static let success = adaptive(light: UIColor(red: 0.08, green: 0.45, blue: 0.18, alpha: 1), dark: .systemGreen)
    /// The system secondary colour falls short of 4.5:1 on grouped backgrounds.
    static let secondaryText = adaptive(light: UIColor(white: 0.36, alpha: 1), dark: UIColor(white: 0.72, alpha: 1))
    /// Fill for prominent buttons, whose label is always white.
    static let prominentFill = Color(red: 0, green: 0.45, blue: 0.42)

    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}
