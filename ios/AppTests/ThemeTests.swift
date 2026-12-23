import SwiftUI
import XCTest
@testable import TrainingLog

/// Text colours must reach the WCAG AA ratio of 4.5:1 on the backgrounds the app uses.
final class ThemeTests: XCTestCase {
    private let minimumRatio = 4.5

    func testTextColoursAreReadableInBothAppearances() {
        let colours: [(String, Color)] = [("brand", .brand), ("caution", .caution), ("success", .success), ("secondaryText", .secondaryText)]
        let backgrounds: [UIColor] = [.systemBackground, .secondarySystemGroupedBackground, .systemGroupedBackground]
        for style in [UIUserInterfaceStyle.light, .dark] {
            for (name, colour) in colours {
                for background in backgrounds {
                    XCTAssertGreaterThanOrEqual(ratio(UIColor(colour), background, style), minimumRatio, "\(name) in style \(style.rawValue)")
                }
            }
        }
    }

    func testWhiteLabelsAreReadableOnProminentButtons() {
        XCTAssertGreaterThanOrEqual(ratio(.white, UIColor(Color.prominentFill), .light), minimumRatio)
    }

    private func ratio(_ a: UIColor, _ b: UIColor, _ style: UIUserInterfaceStyle) -> Double {
        let traits = UITraitCollection(userInterfaceStyle: style)
        let values = [a, b].map { luminance($0.resolvedColor(with: traits)) }.sorted()
        return (values[1] + 0.05) / (values[0] + 0.05)
    }

    private func luminance(_ colour: UIColor) -> Double {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0
        colour.getRed(&red, green: &green, blue: &blue, alpha: nil)
        let linear = [red, green, blue].map { value -> Double in
            let channel = Double(value)
            return channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }
}
