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
                Button("Go to Today") { calendar.goToToday() }
                    .keyboardShortcut("t")
                Button("Next Month") { calendar.move(by: 1) }
                    .keyboardShortcut(.rightArrow)
                Button("Previous Month") { calendar.move(by: -1) }
                    .keyboardShortcut(.leftArrow)
                Divider()
            }
        }
    }
}
