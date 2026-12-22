import Foundation
import Observation

enum CalendarMode: CaseIterable {
    case month
    case year
}

/// What the main window shows.
@MainActor
@Observable
final class CalendarNavigator {
    var mode = CalendarMode.month
    private(set) var today: Date
    /// Months between the current month and the one on screen.
    private(set) var offset = 0

    init(today: Date = .now) {
        self.today = today
    }

    /// Moves by months or years, depending on the view.
    func move(by steps: Int) {
        offset += mode == .year ? steps * 12 : steps
    }

    func showMonth(offset: Int) {
        self.offset = offset
        mode = .month
    }

    func goToToday() {
        today = .now
        offset = 0
    }

    /// Moves the highlight when the day changes and keeps the month on screen.
    func refreshToday(now: Date = .now, calendar: Calendar = .current) {
        let old = calendar.dateInterval(of: .month, for: today)?.start ?? today
        let new = calendar.dateInterval(of: .month, for: now)?.start ?? now
        offset -= calendar.dateComponents([.month], from: old, to: new).month ?? 0
        today = now
    }
}
