import AppIntents
import WidgetKit

/// The options shown by right-click > Edit Widget.
struct CalendarConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "3MCal"
    static let description = IntentDescription("Three months side by side.")

    @Parameter(title: "Months", default: .prevCurrentNext)
    var monthLayout: MonthLayout

    @Parameter(title: "Week Starts On", default: .system)
    var weekStart: WeekStart

    // PHASE 2 (EventKit): add `showEvents: Bool` here. It is left out for now because
    // turning it on would do nothing.
}

extension MonthLayout: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Months"
    static let caseDisplayRepresentations: [MonthLayout: DisplayRepresentation] = [
        .prevCurrentNext: "Previous, Current, Next",
        .currentAndNextTwo: "Current and Next Two",
    ]
}

extension WeekStart: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Week Starts On"
    static let caseDisplayRepresentations: [WeekStart: DisplayRepresentation] = [
        .system: "System Setting",
        .monday: "Monday",
        .sunday: "Sunday",
    ]
}
