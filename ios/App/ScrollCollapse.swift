import SwiftUI
import TrainingCore
import UIKit

private struct CollapsesOnScroll<Target: Equatable>: ViewModifier {
    @Binding var isCollapsed: Bool
    let automaticTarget: Target
    @State private var tracker = Tracker()

    /// Changes on every frame while scrolling, so it is not observed: only `isCollapsed` redraws anything.
    private final class Tracker {
        var direction = ScrollDirection()
        var position = 0.0
        var awaitsAutomaticMovement = false
        var ignoresMovementUntil = Date.distantPast
    }
    private struct Position: Equatable { let current: Double; let maximum: Double }

    func body(content: Content) -> some View {
        content
            // `List` does not report scroll phases, so an automatic jump is ignored by time, counted from its first movement
            // because a busy phone can start it late.
            .onChange(of: automaticTarget, initial: true) { tracker.awaitsAutomaticMovement = true }
            .onScrollGeometryChange(for: Position.self) { geometry in
                Position(current: geometry.contentOffset.y + geometry.contentInsets.top,
                         maximum: geometry.contentSize.height + geometry.contentInsets.top + geometry.contentInsets.bottom - geometry.containerSize.height)
            } action: { _, new in
                tracker.position = new.current
                if tracker.awaitsAutomaticMovement {
                    tracker.awaitsAutomaticMovement = false
                    tracker.ignoresMovementUntil = Date().addingTimeInterval(0.8)
                }
                guard Date() > tracker.ignoresMovementUntil else { return tracker.direction.reset(isCollapsed: isCollapsed, at: new.current) }
                tracker.direction.update(position: new.current, maximum: new.maximum)
                if isCollapsed != tracker.direction.isCollapsed { isCollapsed = tracker.direction.isCollapsed }
            }
            .onChange(of: isCollapsed) { tracker.direction.reset(isCollapsed: isCollapsed, at: tracker.position) }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in isCollapsed = true }
    }
}

extension View {
    /// Collapses floating controls while the user scrolls down or types, and restores them when scrolling back up.
    /// The list scrolls itself when `automaticTarget` changes, which leaves the controls as they are.
    func collapsesOnScroll(_ isCollapsed: Binding<Bool>, automaticTarget: some Equatable) -> some View {
        modifier(CollapsesOnScroll(isCollapsed: isCollapsed, automaticTarget: automaticTarget))
    }

    /// Large title on the same line as the toolbar buttons, without the empty band above it.
    func compactLargeTitle() -> some View { toolbarTitleDisplayMode(.inlineLarge) }
}
