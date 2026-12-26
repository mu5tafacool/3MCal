import SwiftUI

@main
struct ThreeMonthCalendarApp: App {
    // Written without `@State`, which newer SDKs can only compile with the full Xcode.
    private let calendar = State(initialValue: CalendarNavigator())

    var body: some Scene {
        // A click on the widget opens this window.
        Window("3MCal", id: "main") {
            CalendarView(navigator: calendar.wrappedValue)
        }
        .defaultSize(width: 860, height: 680)
        .commands {
            CommandGroup(after: .toolbar) {
                // The same shortcuts as in Apple Calendar.
                Button("By Month") { calendar.wrappedValue.mode = .month }
                    .keyboardShortcut("3")
                Button("By Year") { calendar.wrappedValue.mode = .year }
                    .keyboardShortcut("4")
                Divider()
                Button("Go to Today") { calendar.wrappedValue.goToToday() }
                    .keyboardShortcut("t")
                Button("Next") { calendar.wrappedValue.move(by: 1) }
                    .keyboardShortcut(.rightArrow)
                Button("Previous") { calendar.wrappedValue.move(by: -1) }
                    .keyboardShortcut(.leftArrow)
                Divider()
            }
        }
    }
}
