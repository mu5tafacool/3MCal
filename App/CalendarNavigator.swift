import Foundation
import Observation

/// The month shown in the main window.
@MainActor
@Observable
final class CalendarNavigator {
    private(set) var today = Date.now
    /// Months away from the current month.
    private(set) var offset = 0

    func move(by months: Int) {
        offset += months
    }

    func goToToday() {
        today = .now
        offset = 0
    }

    /// Moves the highlight when the day changes and keeps the month on screen.
    func refreshToday(calendar: Calendar = .current) {
        let now = Date.now
        let old = calendar.dateInterval(of: .month, for: today)?.start ?? today
        let new = calendar.dateInterval(of: .month, for: now)?.start ?? now
        offset -= calendar.dateComponents([.month], from: old, to: new).month ?? 0
        today = now
    }
}
