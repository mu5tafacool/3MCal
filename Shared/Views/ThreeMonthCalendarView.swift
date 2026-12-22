import SwiftUI
import WidgetKit

struct ThreeMonthCalendarView: View {
    let months: [CalendarMonth]
    let weekdaySymbols: [String]
    let style: CalendarStyle
    /// In the widget, a click on a month opens it in the app.
    var linksMonths = false

    var body: some View {
        let currentYear = months.first(where: \.isCurrent)?.year

        HStack(spacing: style.monthSpacing) {
            ForEach(months) { month in
                let view = MonthView(month: month, weekdaySymbols: weekdaySymbols, style: style,
                                     showsYear: month.year != currentYear)
                if linksMonths {
                    Link(destination: AppLink.month(year: month.year, month: month.month)) { view }
                        .buttonStyle(.plain)
                } else {
                    view
                }
            }
        }
        .padding(style.padding)
    }
}

struct MonthView: View {
    let month: CalendarMonth
    let weekdaySymbols: [String]
    let style: CalendarStyle
    var showsYear = false

    var body: some View {
        VStack(spacing: 0) {
            Text(verbatim: showsYear ? "\(month.title) \(month.year)" : month.title)
                .font(.system(size: style.titleSize, weight: .semibold))
                .foregroundStyle(month.isCurrent ? AnyShapeStyle(Color.calendarHighlight) : AnyShapeStyle(.secondary))
                .widgetAccentable(month.isCurrent)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.leading, style.daySize * 0.2)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: 0) {
                ForEach(weekdaySymbols.indices, id: \.self) { index in
                    Color.clear.overlay {
                        Text(weekdaySymbols[index])
                            .font(.system(size: style.weekdaySize, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .fixedSize()
                    }
                }
            }
            .accessibilityHidden(true)

            ForEach(0..<month.days.count / 7, id: \.self) { week in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { column in
                        // The clear color sets the size, so every column is equally wide and
                        // days stay under their weekday whatever the numbers measure.
                        Color.clear.overlay {
                            DayCell(day: month.days[week * 7 + column], style: style)
                        }
                    }
                }
            }
        }
    }
}

private struct DayCell: View {
    @Environment(\.widgetRenderingMode) private var renderingMode

    let day: CalendarDay?
    let style: CalendarStyle

    var body: some View {
        if let day {
            number(day)
                // An overlay takes no space, so dots never move the numbers.
                .overlay(alignment: .bottom) { dots(day) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).day().month(.wide)))
                .accessibilityValue(day.isToday ? Text("Today") : Text(verbatim: ""))
        }
    }

    @ViewBuilder
    private func number(_ day: CalendarDay) -> some View {
        let text = Text(verbatim: "\(day.dayNumber)")
            .font(.system(size: style.daySize, weight: day.isToday ? .bold : .semibold))
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
            .frame(width: style.badgeSize, height: style.badgeSize)

        if !day.isToday {
            text.foregroundStyle(day.isWeekend ? .secondary : .primary)
        } else if renderingMode == .fullColor {
            text
                .foregroundStyle(Color.white)
                .background(Color.calendarHighlight, in: .circle)
        } else {
            // macOS removes color from desktop widgets that are in the background. Cutting the
            // number out of the circle keeps today readable without color.
            Circle()
                .frame(width: style.badgeSize, height: style.badgeSize)
                .overlay { text.blendMode(.destinationOut) }
                .compositingGroup()
                .widgetAccentable()
        }
    }

    private func dots(_ day: CalendarDay) -> some View {
        HStack(spacing: style.dotSize * 0.6) {
            ForEach(day.events.prefix(style.maxDots)) { event in
                Circle()
                    .fill(Color(hex: event.colorHex) ?? .secondary)
                    .frame(width: style.dotSize, height: style.dotSize)
            }
        }
        .offset(y: style.dotSize)
    }
}

extension Color {
    /// The system red, as in Apple's Calendar widget. It adapts to Light and Dark mode.
    static let calendarHighlight = Color(nsColor: .systemRed)

    /// "#RRGGBB" or "RRGGBB".
    init?(hex: String) {
        let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
