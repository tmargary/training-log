import SwiftUI

/// The button of the moments that matter: starting a workout and logging a set. It gives way deeply under the
/// finger with a firm tap, and springs back past its size.
struct PunchButtonStyle: ButtonStyle {
    /// Off for a label that draws its own background.
    var isFilled = true

    func makeBody(configuration: Configuration) -> some View { Punch(configuration: configuration, isFilled: isFilled) }

    private struct Punch: View {
        let configuration: Configuration
        let isFilled: Bool
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let isDown = configuration.isPressed
            configuration.label
                .foregroundStyle(.white)
                .padding(.horizontal, isFilled ? 14 : 0).padding(.vertical, isFilled ? 7 : 0)
                .background(isFilled ? Color.prominentFill : .clear, in: Capsule())
                .brightness(isDown ? 0.12 : 0)
                .opacity(isEnabled ? 1 : 0.5)
                .animation(reduceMotion ? nil : Motion.enter, value: isEnabled)
                .contentShape(Capsule())
                .scaleEffect(isDown && !reduceMotion ? 0.93 : 1)
                // Down at once, and back with a bounce.
                .animation(reduceMotion ? nil : isDown ? .easeOut(duration: 0.08) : .spring(duration: 0.45, bounce: 0.55), value: isDown)
                .sensoryFeedback(.impact(flexibility: .rigid, intensity: 0.8), trigger: isDown) { _, down in down }
        }
    }
}

extension ButtonStyle where Self == PunchButtonStyle {
    static var punch: PunchButtonStyle { PunchButtonStyle() }
}

/// A ring that leaves the button after a set was logged.
private struct Ripple: ViewModifier {
    let isFresh: () -> Bool
    @State private var ripples = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Frame {
        /// How far the ring has spread. It is gone at one.
        var spread = 1.0
    }

    func body(content: Content) -> some View {
        content
            .keyframeAnimator(initialValue: Frame(), trigger: ripples) { view, frame in
                view.overlay {
                    Capsule().stroke(Color.brand, lineWidth: 3)
                        .scaleEffect(x: 1 + frame.spread * 0.07, y: 1 + frame.spread * 0.7)
                        .opacity(1 - frame.spread)
                        .allowsHitTesting(false)
                }
            } keyframes: { _ in
                KeyframeTrack(\.spread) {
                    MoveKeyframe(0)
                    CubicKeyframe(1, duration: 0.55)
                }
            }
            .onAppear { if !reduceMotion, isFresh() { ripples += 1 } }
    }
}

extension View {
    /// Plays once when this appears while `isFresh`, like `lands`.
    func ripples(when isFresh: @escaping () -> Bool) -> some View { modifier(Ripple(isFresh: isFresh)) }
}
