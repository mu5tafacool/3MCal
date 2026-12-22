import AppKit
import SwiftUI

extension View {
    /// Calls `action` with 1 (next) or -1 (previous) for each two-finger swipe in this window.
    func onTrackpadSwipe(perform action: @escaping (Int) -> Void) -> some View {
        background(SwipeReader(action: action))
    }
}

private struct SwipeReader: NSViewRepresentable {
    let action: (Int) -> Void

    func makeNSView(context: Context) -> SwipeView { SwipeView() }

    func updateNSView(_ view: SwipeView, context: Context) { view.action = action }
}

private final class SwipeView: NSView {
    var action: (Int) -> Void = { _ in }
    private var tracker = SwipeTracker()
    private var monitor: Any?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        guard window != nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            self?.handle(event)
            return event
        }
    }

    private func handle(_ event: NSEvent) {
        // Mouse wheels have no phase. Momentum is the movement after the fingers lift.
        guard event.window === window, !event.phase.isEmpty, event.momentumPhase.isEmpty else { return }
        let step = tracker.add(
            deltaX: event.scrollingDeltaX,
            deltaY: event.scrollingDeltaY,
            begins: event.phase.contains(.began)
        )
        if let step { action(step) }
    }
}
