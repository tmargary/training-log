/// Decides when floating controls should shrink, from successive scroll positions.
///
/// A change needs a clear movement in one direction, measured from the furthest point reached, so small finger
/// movements do not make the controls flicker.
public struct ScrollDirection: Equatable, Sendable {
    public private(set) var isCollapsed = false
    private var anchor = 0.0
    private let distance: Double

    public init(distance: Double = 24) { self.distance = distance }

    /// `maximum` is the last reachable position. Bouncing past either end is not scrolling.
    public mutating func update(position: Double, maximum: Double) {
        let position = min(max(0, position), max(0, maximum))
        if position == 0 { reset(isCollapsed: false, at: 0) }
        else if isCollapsed {
            anchor = max(anchor, position)
            if anchor - position > distance { reset(isCollapsed: false, at: position) }
        } else {
            anchor = min(anchor, position)
            if position - anchor > distance { reset(isCollapsed: true, at: position) }
        }
    }

    /// Continues from a position the app or another control chose.
    public mutating func reset(isCollapsed: Bool, at position: Double) {
        self.isCollapsed = isCollapsed
        anchor = position
    }
}
