import SwiftUI
import TrainingCore

/// Plates to load on each side of the bar for a given total weight.
struct PlateLoadingRow: View {
    let loading: PlateLoading
    let language: TrainingLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 3) {
                ForEach(Array(loading.perSide.enumerated()), id: \.offset) { _, plate in
                    RoundedRectangle(cornerRadius: 2).fill(Color.plate(plate).gradient)
                        .strokeBorder(Color.primary.opacity(0.2), lineWidth: 0.5)
                       .frame(width: plate >= 15 ? 11 : 7, height: 12 + plate / 25 * 22)
                }
            }.motion(Motion.value, value: loading).accessibilityHidden(true)
            Text(summary).font(.caption).foregroundStyle(Color.secondaryText)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("plate-loading")
    }

    private var summary: String {
        let kg = language.text("kg", "կգ")
        let bar = "\(language.text("bar", "ձող")) \(loading.bar.formatted()) \(kg)"
        if loading.isLighterThanBar { return language.text("Lighter than the ", "Ավելի թեթև է, քան ") + bar }
        guard !loading.perSide.isEmpty else { return language.text("Only the ", "Միայն ") + bar }
        let plates = loading.perSide.map { $0.formatted() }.joined(separator: " + ")
        let rest = loading.remainder > 0 ? " · \(loading.remainder.formatted()) \(kg) " + language.text("left over", "չի հավաքվում") : ""
        return "\(plates) \(language.text("per side", "ամեն կողմում")) · \(bar)\(rest)"
    }
}
