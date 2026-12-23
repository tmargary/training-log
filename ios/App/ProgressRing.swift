import SwiftUI

/// Circular progress that fills from empty when it first appears and then follows its value.
struct ProgressRing<Label: View>: View {
    let progress: Double
    var colour = Color.mint
    var lineWidth: CGFloat = 10
    @ViewBuilder let label: Label
    @State private var shown = 0.0

    var body: some View {
        ZStack {
            Circle().stroke(colour.opacity(0.16), lineWidth: lineWidth)
            Circle().trim(from: 0, to: shown)
                .stroke(colour.gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(shown > 0 ? 1 : 0)
            label
        }
        .motion(Motion.reveal, value: shown)
        .onChange(of: progress, initial: true) { shown = min(1, max(0, progress)) }
    }
}
