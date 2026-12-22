// PHASE 2 (EventKit)
//
// The grid UI already draws `CalendarDay.events`, so it does not change. To add Apple Calendar:
//
// 1. project.yml: add NSCalendarsFullAccessUsageDescription to the app's Info.plist, and the
//    com.apple.security.personal-information.calendars entitlement to the app and the widget.
// 2. Here: add `struct EventKitEventProvider: CalendarEventProviding`. It reads events from an
//    EKEventStore and groups them by `calendar.startOfDay(for:)`; an event that spans several
//    days goes under each of them.
// 3. App/WidgetInfoView.swift: enable the toggle and call `requestFullAccessToEvents()` there.
//    A widget cannot show the permission prompt itself.
// 4. Widget/CalendarTimelineProvider.swift: replace NoOpEventProvider with it, and add a
//    `showEvents` parameter to CalendarConfigurationIntent.
//
// 5. App: on EKEventStoreChanged, call WidgetCenter.shared.reloadAllTimelines(). The widget also
//    needs a refresh every few hours, for changes made while the app is closed. Today it only
//    refreshes at midnight.
// 6. To show event titles in the month view, add a title to CalendarEventIndicator.
//
// Note: with local (ad-hoc) signing, macOS may ask for calendar access again after each rebuild.
