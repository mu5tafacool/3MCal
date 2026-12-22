import Foundation

/// Pure date math: the same calendar and inputs always give the same grid.
/// The grid is always Gregorian. Language, time zone and first weekday come from the given calendar.
struct CalendarGridEngine: Sendable {
    let calendar: Calendar

    init(calendar source: Calendar = .current, weekStart: WeekStart = .system) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = source.locale
        calendar.timeZone = source.timeZone
        calendar.firstWeekday = weekStart.firstWeekday ?? source.firstWeekday
        self.calendar = calendar
    }

    private var locale: Locale { calendar.locale ?? .current }

    /// Formats dates with the same calendar as the grid.
    var dateStyle: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
    }

    /// One-letter weekday names, starting from the first day of the week.
    var weekdaySymbols: [String] { fromFirstWeekday(calendar.veryShortStandaloneWeekdaySymbols) }

    /// Weekday names such as "Mon", starting from the first day of the week.
    var shortWeekdaySymbols: [String] { fromFirstWeekday(calendar.shortStandaloneWeekdaySymbols) }

    private func fromFirstWeekday(_ symbols: [String]) -> [String] {
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    /// The date of any cell, also for the empty cells before and after the month.
    func date(ofCell index: Int, in month: CalendarMonth) -> Date {
        let leading = month.days.prefix { $0 == nil }.count
        return day(index - leading, from: month.referenceDate)
    }

    func months(
        layout: MonthLayout,
        today: Date,
        events: [Date: [CalendarEventIndicator]] = [:]
    ) -> [CalendarMonth] {
        layout.offsets.map { month(offset: $0, today: today, events: events) }
    }

    /// All months of the year that contains the month at `offset`. `firstOffset` belongs to the
    /// first of them.
    func year(offset: Int, today: Date) -> (firstOffset: Int, months: [CalendarMonth]) {
        let shown = monthStart(offset: offset, today: today)
        let firstOffset = offset - (calendar.component(.month, from: shown) - 1)
        let count = calendar.range(of: .month, in: .year, for: shown)?.count ?? 12
        return (firstOffset, (0..<count).map { month(offset: firstOffset + $0, today: today) })
    }

    /// First moment of the first month to first moment after the last one.
    func interval(layout: MonthLayout, today: Date) -> DateInterval {
        let start = monthStart(offset: layout.offsets.first ?? 0, today: today)
        let end = monthStart(offset: (layout.offsets.last ?? 0) + 1, today: today)
        return DateInterval(start: start, end: end)
    }

    func month(
        offset: Int,
        today: Date,
        events: [Date: [CalendarEventIndicator]] = [:]
    ) -> CalendarMonth {
        let start = monthStart(offset: offset, today: today)
        let dayCount = calendar.range(of: .day, in: .month, for: start)?.count ?? 0
        let weekday = calendar.component(.weekday, from: start)
        let leading = (weekday - calendar.firstWeekday + 7) % 7

        var days = [CalendarDay?](repeating: nil, count: CalendarMonth.cellCount)
        for index in 0..<dayCount {
            let date = day(index, from: start)
            days[leading + index] = CalendarDay(
                date: date,
                dayNumber: index + 1,
                isToday: calendar.isDate(date, inSameDayAs: today),
                isWeekend: calendar.isDateInWeekend(date),
                events: events[date] ?? []
            )
        }

        let monthNumber = calendar.component(.month, from: start)
        return CalendarMonth(
            year: calendar.component(.year, from: start),
            month: monthNumber,
            referenceDate: start,
            title: calendar.standaloneMonthSymbols[monthNumber - 1].uppercased(with: locale),
            isCurrent: calendar.isDate(start, equalTo: today, toGranularity: .month),
            days: days
        )
    }

    /// `now`, then the start of each following day. The widget gets several days in advance,
    /// so the highlighted day changes on time even if macOS delays a refresh.
    func timelineDates(from now: Date, days: Int = 7) -> [Date] {
        let today = calendar.startOfDay(for: now)
        let upcoming = (1...max(days, 1)).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: today).map(calendar.startOfDay(for:))
        }
        return [now] + upcoming
    }

    /// Months between the month of `today` and the given one.
    func offset(year: Int, month: Int, today: Date) -> Int {
        (year - calendar.component(.year, from: today)) * 12 + month - calendar.component(.month, from: today)
    }

    private func monthStart(offset: Int, today: Date) -> Date {
        let current = calendar.dateInterval(of: .month, for: today)?.start ?? calendar.startOfDay(for: today)
        return calendar.startOfDay(for: calendar.date(byAdding: .month, value: offset, to: current) ?? current)
    }

    /// Start of the day, `count` days after `start`. Some places change the clock at midnight,
    /// so a day can start at 01:00, and adding days alone would keep that hour.
    private func day(_ count: Int, from start: Date) -> Date {
        calendar.startOfDay(for: calendar.date(byAdding: .day, value: count, to: start) ?? start)
    }
}
