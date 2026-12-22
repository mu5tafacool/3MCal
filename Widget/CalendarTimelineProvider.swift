import WidgetKit

struct CalendarEntry: TimelineEntry {
    let date: Date
    let months: [CalendarMonth]
    let weekdaySymbols: [String]
    let shortWeekdaySymbols: [String]
}

struct CalendarTimelineProvider: AppIntentTimelineProvider {
    // PHASE 2 (EventKit): replace with EventKitEventProvider when `showEvents` is on.
    var eventProvider: any CalendarEventProviding = NoOpEventProvider()

    func placeholder(in context: Context) -> CalendarEntry {
        entry(for: .now, engine: CalendarGridEngine(), layout: .prevCurrentNext, events: [:])
    }

    func snapshot(for configuration: CalendarConfigurationIntent, in context: Context) async -> CalendarEntry {
        await entries(for: [.now], configuration: configuration)[0]
    }

    func timeline(for configuration: CalendarConfigurationIntent, in context: Context) async -> Timeline<CalendarEntry> {
        let dates = CalendarGridEngine().timelineDates(from: .now)
        // Ask for a refresh at the next midnight. The later entries cover a delayed refresh.
        return Timeline(
            entries: await entries(for: dates, configuration: configuration),
            policy: .after(dates[1])
        )
    }

    private func entries(for dates: [Date], configuration: CalendarConfigurationIntent) async -> [CalendarEntry] {
        let engine = CalendarGridEngine(weekStart: configuration.weekStart)
        let layout = configuration.monthLayout
        let start = engine.interval(layout: layout, today: dates[0]).start
        let end = engine.interval(layout: layout, today: dates[dates.count - 1]).end
        let events = await eventProvider.fetchEventIndicators(from: start, to: end)
        return dates.map { entry(for: $0, engine: engine, layout: layout, events: events) }
    }

    private func entry(
        for date: Date,
        engine: CalendarGridEngine,
        layout: MonthLayout,
        events: [Date: [CalendarEventIndicator]]
    ) -> CalendarEntry {
        CalendarEntry(
            date: date,
            months: engine.months(layout: layout, today: date, events: events),
            weekdaySymbols: engine.weekdaySymbols,
            shortWeekdaySymbols: engine.shortWeekdaySymbols
        )
    }
}
