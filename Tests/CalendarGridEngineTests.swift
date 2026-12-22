import XCTest

final class CalendarGridEngineTests: XCTestCase {
    private func makeCalendar(zone: String = "Europe/Istanbul", locale: String = "en_US") -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        calendar.locale = Locale(identifier: locale)
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0,
                      in calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func month(_ year: Int, _ month: Int, weekStart: WeekStart = .monday) -> CalendarMonth {
        let calendar = makeCalendar()
        return CalendarGridEngine(calendar: calendar, weekStart: weekStart)
            .month(offset: 0, today: date(year, month, 15, in: calendar))
    }

    private func leadingEmptyCells(_ month: CalendarMonth) -> Int {
        month.days.prefix { $0 == nil }.count
    }

    // MARK: Month length

    func testFebruaryLength() {
        XCTAssertEqual(month(2024, 2).days.compactMap { $0 }.count, 29)
        XCTAssertEqual(month(2028, 2).days.compactMap { $0 }.count, 29)
        XCTAssertEqual(month(2026, 2).days.compactMap { $0 }.count, 28)
    }

    func testDaysAreNumberedInOrder() {
        XCTAssertEqual(month(2026, 12).days.compactMap { $0?.dayNumber }, Array(1...31))
    }

    // MARK: Year boundaries

    func testDecemberWindowReachesNextYear() {
        let calendar = makeCalendar()
        let months = CalendarGridEngine(calendar: calendar)
            .months(layout: .prevCurrentNext, today: date(2026, 12, 31, 23, 59, in: calendar))
        XCTAssertEqual(months.map(\.month), [11, 12, 1])
        XCTAssertEqual(months.map(\.year), [2026, 2026, 2027])
        XCTAssertEqual(months.map(\.isCurrent), [false, true, false])
    }

    func testJanuaryWindowReachesPreviousYear() {
        let calendar = makeCalendar()
        let months = CalendarGridEngine(calendar: calendar)
            .months(layout: .prevCurrentNext, today: date(2027, 1, 1, 0, 0, in: calendar))
        XCTAssertEqual(months.map(\.month), [12, 1, 2])
        XCTAssertEqual(months.map(\.year), [2026, 2027, 2027])
    }

    func testCurrentAndNextTwoLayout() {
        let calendar = makeCalendar()
        let engine = CalendarGridEngine(calendar: calendar)
        let today = date(2026, 11, 30, in: calendar)
        XCTAssertEqual(engine.months(layout: .currentAndNextTwo, today: today).map(\.month), [11, 12, 1])

        let interval = engine.interval(layout: .currentAndNextTwo, today: today)
        XCTAssertEqual(interval.start, date(2026, 11, 1, 0, in: calendar))
        XCTAssertEqual(interval.end, date(2027, 2, 1, 0, in: calendar))
    }

    func testLastDayOfLongMonthDoesNotSkipShortMonth() {
        let calendar = makeCalendar()
        let months = CalendarGridEngine(calendar: calendar)
            .months(layout: .prevCurrentNext, today: date(2027, 1, 31, in: calendar))
        XCTAssertEqual(months.map(\.month), [12, 1, 2])
    }

    func testYearContainsShownMonth() {
        let calendar = makeCalendar()
        let engine = CalendarGridEngine(calendar: calendar)
        let today = date(2026, 12, 22, in: calendar)

        let thisYear = engine.year(offset: 0, today: today)
        XCTAssertEqual(thisYear.firstOffset, -11)
        XCTAssertEqual(thisYear.months.map(\.month), Array(1...12))
        XCTAssertEqual(Set(thisYear.months.map(\.year)), [2026])

        let nextYear = engine.year(offset: 3, today: today)
        XCTAssertEqual(nextYear.firstOffset, 1)
        XCTAssertEqual(Set(nextYear.months.map(\.year)), [2027])
        XCTAssertFalse(nextYear.months.contains(where: \.isCurrent))
    }

    // MARK: Grid shape

    func testLeadingEmptyCells() {
        // 1 December 2026 is a Tuesday, 1 November 2026 a Sunday, 1 February 2027 a Monday.
        XCTAssertEqual(leadingEmptyCells(month(2026, 12, weekStart: .monday)), 1)
        XCTAssertEqual(leadingEmptyCells(month(2026, 12, weekStart: .sunday)), 2)
        XCTAssertEqual(leadingEmptyCells(month(2026, 11, weekStart: .monday)), 6)
        XCTAssertEqual(leadingEmptyCells(month(2026, 11, weekStart: .sunday)), 0)
        XCTAssertEqual(leadingEmptyCells(month(2027, 2, weekStart: .monday)), 0)
        XCTAssertEqual(leadingEmptyCells(month(2027, 2, weekStart: .sunday)), 1)
    }

    func testEveryMonthHasSixWeeks() {
        for number in 1...12 {
            XCTAssertEqual(month(2027, number).days.count, 42)
        }
        // August 2027 needs the sixth row.
        XCTAssertNotNil(month(2027, 8).days[35])
    }

    func testWeekdaySymbolsFollowWeekStart() {
        let calendar = makeCalendar()
        XCTAssertEqual(CalendarGridEngine(calendar: calendar, weekStart: .monday).weekdaySymbols,
                       ["M", "T", "W", "T", "F", "S", "S"])
        XCTAssertEqual(CalendarGridEngine(calendar: calendar, weekStart: .sunday).weekdaySymbols,
                       ["S", "M", "T", "W", "T", "F", "S"])
    }

    func testSystemWeekStartKeepsCalendarSetting() {
        var calendar = makeCalendar()
        calendar.firstWeekday = 7
        XCTAssertEqual(CalendarGridEngine(calendar: calendar, weekStart: .system).calendar.firstWeekday, 7)
    }

    // MARK: Days

    func testOnlyTodayIsMarked() {
        let calendar = makeCalendar()
        let months = CalendarGridEngine(calendar: calendar)
            .months(layout: .prevCurrentNext, today: date(2026, 12, 22, in: calendar))
        let marked = months.flatMap(\.days).compactMap { $0 }.filter(\.isToday)
        XCTAssertEqual(marked.map(\.dayNumber), [22])
    }

    func testWeekendsAreMarked() {
        let weekend = month(2026, 12).days.compactMap { $0 }.filter(\.isWeekend).map(\.dayNumber)
        XCTAssertEqual(weekend, [5, 6, 12, 13, 19, 20, 26, 27])
    }

    func testEventsLandOnTheirDay() {
        let calendar = makeCalendar()
        let event = CalendarEventIndicator(id: "1", colorHex: "#0A84FF", isAllDay: false)
        let result = CalendarGridEngine(calendar: calendar).month(
            offset: 0,
            today: date(2026, 12, 22, in: calendar),
            events: [date(2026, 12, 24, 0, in: calendar): [event]]
        )
        let days = result.days.compactMap { $0 }.filter { !$0.events.isEmpty }
        XCTAssertEqual(days.map(\.dayNumber), [24])
        XCTAssertEqual(days.first?.events, [event])
    }

    func testTitleUsesLocale() {
        func title(_ locale: String, month: Int) -> String {
            let calendar = makeCalendar(locale: locale)
            return CalendarGridEngine(calendar: calendar)
                .month(offset: 0, today: date(2026, month, 1, in: calendar)).title
        }
        XCTAssertEqual(title("en_TR", month: 12), "DECEMBER")
        XCTAssertEqual(title("tr_TR", month: 12), "ARALIK")
        XCTAssertEqual(title("tr_TR", month: 4), "NİSAN")
    }

    func testEmptyCellsGetDatesFromNeighborMonths() {
        // 1 December 2026 is a Tuesday, so the grid runs from Monday 30 November to 10 January.
        let calendar = makeCalendar()
        let engine = CalendarGridEngine(calendar: calendar, weekStart: .monday)
        let december = engine.month(offset: 0, today: date(2026, 12, 22, in: calendar))
        XCTAssertEqual(engine.date(ofCell: 0, in: december), date(2026, 11, 30, 0, in: calendar))
        XCTAssertEqual(engine.date(ofCell: 1, in: december), december.days[1]?.date)
        XCTAssertEqual(engine.date(ofCell: 41, in: december), date(2027, 1, 10, 0, in: calendar))
    }

    func testGridIsGregorianForOtherSystemCalendars() {
        let today = date(2027, 2, 20, in: makeCalendar())
        for identifier in [Calendar.Identifier.hebrew, .buddhist, .islamicUmmAlQura] {
            var calendar = Calendar(identifier: identifier)
            calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
            calendar.locale = Locale(identifier: "en_US")
            let year = CalendarGridEngine(calendar: calendar).year(offset: 0, today: today)
            XCTAssertEqual(year.months.map(\.month), Array(1...12))
            XCTAssertEqual(year.months.first?.year, 2027)
        }
    }

    func testDaysStartAtMidnightWhenClockChangesAtMidnight() {
        // In Havana, 1 April 2012 started at 01:00.
        let calendar = makeCalendar(zone: "America/Havana")
        let engine = CalendarGridEngine(calendar: calendar)
        for offset in -1...1 {
            let days = engine.month(offset: offset, today: date(2012, 4, 15, in: calendar)).days.compactMap { $0 }
            XCTAssertEqual(days.map(\.date), days.map { calendar.startOfDay(for: $0.date) })
            XCTAssertEqual(days.map(\.dayNumber), days.map { calendar.component(.day, from: $0.date) })
        }
    }

    // MARK: Links

    func testMonthLinks() {
        let link = AppLink.month(year: 2027, month: 1)
        XCTAssertEqual(AppLink.parseMonth(link)?.year, 2027)
        XCTAssertEqual(AppLink.parseMonth(link)?.month, 1)
        for bad in ["threemonthcalendar://month/2027/13", "threemonthcalendar://month/2027", "https://month/2027/1"] {
            XCTAssertNil(AppLink.parseMonth(URL(string: bad)!), bad)
        }
        let calendar = makeCalendar()
        let engine = CalendarGridEngine(calendar: calendar)
        let today = date(2026, 12, 22, in: calendar)
        XCTAssertEqual(engine.offset(year: 2027, month: 1, today: today), 1)
        XCTAssertEqual(engine.offset(year: 2026, month: 11, today: today), -1)
    }

    // MARK: Timeline

    func testTimelineStartsNowThenChangesAtEachMidnight() {
        let calendar = makeCalendar()
        let now = date(2026, 12, 30, 18, 45, in: calendar)
        let dates = CalendarGridEngine(calendar: calendar).timelineDates(from: now, days: 3)
        XCTAssertEqual(dates, [
            now,
            date(2026, 12, 31, 0, in: calendar),
            date(2027, 1, 1, 0, in: calendar),
            date(2027, 1, 2, 0, in: calendar),
        ])
    }

    func testDaylightSavingChanges() {
        // Berlin moves the clock on 28 March 2027 (23-hour day) and 31 October 2027 (25-hour day).
        let calendar = makeCalendar(zone: "Europe/Berlin")
        let engine = CalendarGridEngine(calendar: calendar)
        for (monthNumber, day) in [(3, 28), (10, 31)] {
            let today = date(2027, monthNumber, day, 0, 30, in: calendar)
            let dates = engine.timelineDates(from: today, days: 2)
            XCTAssertEqual(dates[1], calendar.startOfDay(for: dates[1]))
            XCTAssertFalse(calendar.isDate(dates[1], inSameDayAs: today))
            XCTAssertEqual(engine.month(offset: 0, today: today).days.compactMap { $0?.dayNumber }, Array(1...31))
        }
    }
}
