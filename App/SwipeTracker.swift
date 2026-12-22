import CoreGraphics

/// Turns a two-finger trackpad scroll into one step per swipe.
struct SwipeTracker {
    /// Points the fingers must move, so that small movements do nothing.
    static let threshold: CGFloat = 40

    private var x: CGFloat = 0
    private var y: CGFloat = 0
    private var hasFired = false

    /// Returns 1 for next, -1 for previous, or `nil` when there is nothing to do.
    /// Works sideways and up or down, because Apple Calendar uses both.
    mutating func add(deltaX: CGFloat, deltaY: CGFloat, begins: Bool) -> Int? {
        if begins { self = SwipeTracker() }
        guard !hasFired else { return nil }
        x += deltaX
        y += deltaY
        let distance = abs(x) > abs(y) ? x : y
        guard abs(distance) >= Self.threshold else { return nil }
        hasFired = true
        return distance < 0 ? 1 : -1
    }
}
