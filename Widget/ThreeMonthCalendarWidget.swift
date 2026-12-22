import SwiftUI
import WidgetKit

@main
struct ThreeMonthCalendarWidgetBundle: WidgetBundle {
    var body: some Widget {
        ThreeMonthCalendarWidget()
        ThreeMonthCalendarLargeWidget()
    }
}

/// Medium. Each size is its own widget, because the gallery shows both at the same width and
/// only the name can tell them apart.
struct ThreeMonthCalendarWidget: Widget {
    var body: some WidgetConfiguration {
        calendarConfiguration(kind: "ThreeMonthCalendarWidget", style: .compact)
            .configurationDisplayName("3MCal")
            .description("Three months side by side.")
            .supportedFamilies([.systemMedium])
    }
}

struct ThreeMonthCalendarLargeWidget: Widget {
    var body: some WidgetConfiguration {
        calendarConfiguration(kind: "ThreeMonthCalendarLargeWidget", style: .spacious)
            .configurationDisplayName("3MCal Large")
            .description("Three months in large size.")
            .supportedFamilies([.systemExtraLarge])
    }
}

@MainActor
private func calendarConfiguration(kind: String, style: CalendarStyle) -> some WidgetConfiguration {
    AppIntentConfiguration(
        kind: kind,
        intent: CalendarConfigurationIntent.self,
        provider: CalendarTimelineProvider()
    ) { entry in
        ThreeMonthCalendarView(
            months: entry.months,
            weekdaySymbols: entry.weekdaySymbols,
            style: style
        )
        .containerBackground(.fill.tertiary, for: .widget)
    }
    // The view sets its own padding, so three months fit in the medium size.
    .contentMarginsDisabled()
}
