import SwiftUI

/// A single short burst in plate colours for personal records. Draws nothing when Reduce Motion is on.
struct CelebrationBurst: View {
    @State private var start: Date?
    @State private var finished = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let duration = 1.6
    private static let pieces = (0..<44).map { _ in Piece() }

    private struct Piece {
        let angle = Double.random(in: -.pi * 0.92 ... -.pi * 0.08)
        let speed = Double.random(in: 180...430)
        let spin = Double.random(in: -7...7)
        let size = Double.random(in: 5...9)
        let colour = [Color.red, .blue, .yellow, .green, .mint].randomElement() ?? .mint
    }

    var body: some View {
        Group {
            if !reduceMotion && !finished {
                TimelineView(.animation) { timeline in
                    Canvas { context, size in
                        guard let start else { return }
                        draw(at: timeline.date.timeIntervalSince(start), in: &context, size: size)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            start = Date()
            try? await Task.sleep(for: .seconds(Self.duration))
            finished = true
        }
    }

    private func draw(at time: Double, in context: inout GraphicsContext, size: CGSize) {
        let gravity = 520.0
        context.opacity = max(0, 1 - time / Self.duration)
        for piece in Self.pieces {
            let x = size.width / 2 + cos(piece.angle) * piece.speed * time
            let y = size.height * 0.3 + sin(piece.angle) * piece.speed * time + gravity * time * time / 2
            var layer = context
            layer.translateBy(x: x, y: y)
            layer.rotate(by: .radians(piece.spin * time))
            layer.fill(Path(roundedRect: CGRect(x: -piece.size / 2, y: -piece.size / 4, width: piece.size, height: piece.size / 2), cornerRadius: 1), with: .color(piece.colour))
        }
    }
}
