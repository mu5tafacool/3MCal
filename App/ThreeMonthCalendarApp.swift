import SwiftUI

@main
struct ThreeMonthCalendarApp: App {
    @State private var calendar = CalendarNavigator()

    var body: some Scene {
        // A click on the widget opens this window.
        Window("3MCal", id: "main") {
            CalendarView(navigator: calendar)
        }
        .defaultSize(width: 860, height: 680)
        .commands {
            CommandGroup(after: .toolbar) {
                // The same shortcuts as in Apple Calendar.
                Button("By Month") { calendar.mode = .month }
                    .keyboardShortcut("3")
                Button("By Year") { calendar.mode = .year }
                    .keyboardShortcut("4")
                Divider()
                Button("Go to Today") { calendar.goToToday() }
                    .keyboardShortcut("t")
                Button("Next") { calendar.move(by: 1) }
                    .keyboardShortcut(.rightArrow)
                Button("Previous") { calendar.move(by: -1) }
                    .keyboardShortcut(.leftArrow)
                Divider()
            }
        }
    }
}
