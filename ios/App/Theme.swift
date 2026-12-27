import SwiftUI
import UIKit

/// Colours that keep readable contrast in both appearances. Use the system `.mint` and `.orange` only for
/// charts and large graphics, never behind or as text.
extension Color {
    static let brand = adaptive(light: UIColor(red: 0, green: 0.45, blue: 0.42, alpha: 1), dark: .systemMint)
    static let caution = adaptive(light: UIColor(red: 0.62, green: 0.30, blue: 0, alpha: 1), dark: .systemOrange)
    /// Marks personal records. Too light for text.
    static let recordGold = Color(red: 0.98, green: 0.75, blue: 0.18)
    static let success = adaptive(light: UIColor(red: 0.08, green: 0.45, blue: 0.18, alpha: 1), dark: .systemGreen)
    /// The system secondary colour falls short of 4.5:1 on grouped backgrounds.
    static let secondaryText = adaptive(light: UIColor(white: 0.36, alpha: 1), dark: UIColor(white: 0.72, alpha: 1))
    /// Fill for prominent buttons, whose label is always white.
    static let prominentFill = Color(red: 0, green: 0.45, blue: 0.42)

    static let screen = Color(uiColor: .systemGroupedBackground)
    static let cardSurface = Color(uiColor: .secondarySystemGroupedBackground)
    static let imageBackground = Color(uiColor: .tertiarySystemFill)
    /// The background of the clips, the same in light and dark, so that a clip does not flash while it loads.
    static let clipBackground = Color(red: 0.106, green: 0.125, blue: 0.161)

    /// Competition plate colours, matching the web app.
    static func plate(_ kilograms: Double) -> Color {
        switch kilograms {
        case 25, 2.5: Color(red: 0.84, green: 0.15, blue: 0.18)
        case 20: Color(red: 0.15, green: 0.39, blue: 0.79)
        case 15: Color(red: 0.95, green: 0.72, blue: 0.02)
        case 10: Color(red: 0.18, green: 0.55, blue: 0.24)
        case 5: Color(red: 0.91, green: 0.93, blue: 0.93)
        default: Color(red: 0.60, green: 0.63, blue: 0.66)
        }
    }

    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

extension View {
    /// Standard card surface on a grouped screen.
    func card(highlighted: Bool = false) -> some View {
        padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.cardSurface)
                    .overlay {
                        if highlighted {
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .fill(LinearGradient(colors: [.mint.opacity(0.22), .mint.opacity(0.02)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        }
                    }
            }
    }
}

/// Tinted background of the main card in a list.
struct HeroBackground: View {
    var body: some View {
        Color.cardSurface.overlay(LinearGradient(colors: [.mint.opacity(0.28), .mint.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing))
    }
}
