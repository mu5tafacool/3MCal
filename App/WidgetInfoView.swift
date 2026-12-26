import SwiftUI
import WidgetKit

/// How to add the widget, and whether it is already on this Mac.
struct WidgetInfoView: View {
    @Environment(\.scenePhase) private var scenePhase
    // Written without `@State`, which newer SDKs can only compile with the full Xcode.
    /// `nil` until macOS answers, or when it cannot.
    private let widgetCount = State<Int?>(initialValue: nil)

    private let engine = CalendarGridEngine()

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // The medium widget at its real size.
            ThreeMonthCalendarView(
                months: engine.months(layout: .prevCurrentNext, today: .now),
                weekdaySymbols: engine.weekdaySymbols,
                style: .compact
            )
            .frame(width: 344, height: 164)
            .background(.fill.tertiary, in: .rect(cornerRadius: 22))
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 8) {
                status
                Text("Right-click the desktop, choose Edit Widgets, then search for 3MCal.")
                    .foregroundStyle(.secondary)
                Text("To change the months or the first weekday, right-click the widget and choose Edit Widget.")
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)

            Divider()

            Toggle(isOn: .constant(false)) {
                Text("Apple Calendar events")
                Text("Coming soon")
            }
            .toggleStyle(.switch)
            .disabled(true)
        }
        .padding(20)
        .frame(width: 400)
        .task(id: scenePhase) { await refresh() }
    }

    @ViewBuilder
    private var status: some View {
        if let count = widgetCount.wrappedValue {
            Group {
                if count > 0 {
                    Label("The widget is on your Mac.", systemImage: "checkmark.circle.fill")
                } else {
                    Label("The widget is not added yet.", systemImage: "plus.circle")
                }
            }
            .font(.headline)
        }
    }

    private func refresh() async {
        widgetCount.wrappedValue = await withCheckedContinuation { continuation in
            WidgetCenter.shared.getCurrentConfigurations { result in
                continuation.resume(returning: (try? result.get())?.count)
            }
        }
    }
}
