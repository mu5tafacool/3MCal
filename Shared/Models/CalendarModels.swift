import Foundation

struct CalendarEventIndicator: Identifiable, Hashable, Sendable {
    let id: String
    let colorHex: String
    let isAllDay: Bool
}

struct CalendarDay: Hashable, Sendable {
    let date: Date
    let dayNumber: Int
    let isToday: Bool
    let isWeekend: Bool
    let events: [CalendarEventIndicator]
}

struct CalendarMonth: Identifiable, Hashable, Sendable {
    /// Six weeks, so a month never changes height.
    static let cellCount = 42

    let year: Int
    let month: Int
    /// First moment of the month.
    let referenceDate: Date
    /// Month name in the user's language, e.g. "December".
    let title: String
    /// True for the month that contains today.
    let isCurrent: Bool
    /// Always `cellCount` cells; `nil` is an empty cell outside the month.
    let days: [CalendarDay?]

    var id: Date { referenceDate }
}
