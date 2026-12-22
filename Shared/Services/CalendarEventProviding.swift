import Foundation

/// Source of the dots under each day. Dictionary keys are the start of each day
/// in the user's calendar.
protocol CalendarEventProviding: Sendable {
    func fetchEventIndicators(from startDate: Date, to endDate: Date) async -> [Date: [CalendarEventIndicator]]
}

/// Phase 1: no events.
struct NoOpEventProvider: CalendarEventProviding {
    func fetchEventIndicators(from startDate: Date, to endDate: Date) async -> [Date: [CalendarEventIndicator]] {
        [:]
    }
}
