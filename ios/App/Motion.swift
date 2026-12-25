import SwiftUI

/// Shared timing. Entry uses short ease-out curves, so frequent actions such as logging a set stay immediate.
enum Motion {
    static let enter = Animation.easeOut(duration: 0.22)
    static let value = Animation.snappy(duration: 0.35)
    /// Follows a finger that takes hold of something and lets it go.
    static let slide = Animation.spring(duration: 0.35, bounce: 0.3)
    static let reveal = Animation.easeOut(duration: 0.8)
}

private struct ReducibleAnimation<Value: Equatable>: ViewModifier {
    let animation: Animation
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View { content.animation(reduceMotion ? nil : animation, value: value) }
}

private struct RollingNumber: ViewModifier {
    let value: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.monospacedDigit()
            .contentTransition(reduceMotion ? .identity : .numericText(value: value))
            .animation(reduceMotion ? nil : Motion.value, value: value)
    }
}

extension View {
    /// Animates changes of `value`, or applies them at once when Reduce Motion is on.
    func motion<Value: Equatable>(_ animation: Animation, value: Value) -> some View {
        modifier(ReducibleAnimation(animation: animation, value: value))
    }

    /// Rolls digits when the number changes.
    func rollingNumber(_ value: Double) -> some View { modifier(RollingNumber(value: value)) }
}

private struct GoalCelebration: ViewModifier {
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .phaseAnimator([1, 1.06], trigger: trigger) { view, scale in
                view.scaleEffect(reduceMotion ? 1 : scale)
            } animation: { _ in .spring(duration: 0.5, bounce: 0.2) }
            .sensoryFeedback(.success, trigger: trigger)
    }
}

/// Something that takes its place after a set was logged: it grows and slides in, and settles with a small bounce.
private struct Landing: ViewModifier {
    let isFresh: () -> Bool
    let shift: CGFloat
    let ring: Color?
    @State private var landings = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Frame {
        var scale = 1.0
        var shift = 0.0
        /// How far the ring has spread. It is gone at one.
        var spread = 1.0
    }

    func body(content: Content) -> some View {
        content
            .keyframeAnimator(initialValue: Frame(), trigger: landings) { [ring] view, frame in
                view
                    .scaleEffect(frame.scale)
                    .offset(x: frame.shift)
                    .background {
                        if let ring { Circle().stroke(ring, lineWidth: 3).scaleEffect(1 + frame.spread * 0.6).opacity(1 - frame.spread) }
                    }
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    MoveKeyframe(0.4)
                    SpringKeyframe(1, duration: 0.45, spring: Spring(duration: 0.4, bounce: 0.4))
                }
                KeyframeTrack(\.shift) {
                    MoveKeyframe(Double(shift))
                    SpringKeyframe(0, duration: 0.45, spring: Spring(duration: 0.35, bounce: 0.15))
                }
                KeyframeTrack(\.spread) {
                    MoveKeyframe(1)
                    LinearKeyframe(1, duration: 0.15)
                    MoveKeyframe(0)
                    CubicKeyframe(1, duration: 0.45)
                }
            }
            .onAppear { if !reduceMotion, isFresh() { landings += 1 } }
    }
}

extension View {
    /// Plays once when this appears while `isFresh`. Nothing waits for it, and Reduce Motion leaves it out.
    func lands(shift: CGFloat = 0, ring: Color? = nil, when isFresh: @escaping () -> Bool) -> some View {
        modifier(Landing(isFresh: isFresh, shift: shift, ring: ring))
    }

    /// One gentle pulse and a haptic each time `trigger` changes. Only the haptic remains with Reduce Motion.
    func celebratesGoal(trigger: Int) -> some View { modifier(GoalCelebration(trigger: trigger)) }

    /// Marks where a zoom transition starts. Does nothing without a namespace.
    @ViewBuilder
    func zoomSource(_ id: some Hashable, in namespace: Namespace.ID?) -> some View {
        if let namespace { matchedTransitionSource(id: id, in: namespace) } else { self }
    }

    /// Opens this screen from the matching source. Uses the standard transition without a namespace.
    @ViewBuilder
    func zoomDestination(_ id: some Hashable, in namespace: Namespace.ID?) -> some View {
        if let namespace { navigationTransition(.zoom(sourceID: id, in: namespace)) } else { self }
    }
}

/// Counts the time that was seen. A frame that comes late, for example while something loads, must not skip a part.
@MainActor
final class FrameClock {
    private var last: Date?
    private var elapsed: TimeInterval = 0

    func time(at date: Date) -> TimeInterval {
        elapsed += min(max(date.timeIntervalSince(last ?? date), 0), 0.1)
        last = date
        return elapsed
    }
}
