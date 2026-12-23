import SwiftUI

/// Shared timing. Entry uses short ease-out curves, so frequent actions such as logging a set stay immediate.
enum Motion {
    static let enter = Animation.easeOut(duration: 0.22)
    static let value = Animation.snappy(duration: 0.35)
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

extension View {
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
