import SwiftUI

/// The main window: one large month or a whole year, like Apple Calendar.
struct CalendarView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var showsWidgetInfo = false

    let navigator: CalendarNavigator
    private let engine = CalendarGridEngine(weekStart: .system)

    var body: some View {
        let month = engine.month(offset: navigator.offset, today: navigator.today)
        let isYear = navigator.mode == .year

        VStack(alignment: .leading, spacing: 0) {
            Text(month.referenceDate, format: isYear ? .dateTime.year() : .dateTime.month(.wide).year())
                .font(.largeTitle.bold())
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .accessibilityAddTraits(.isHeader)
            ZStack {
                if isYear {
                    YearView(navigator: navigator, engine: engine)
                } else {
                    LargeMonthView(month: month, engine: engine)
                }
            }
            // A new identity for each page makes one page fade into the next.
            .id(isYear ? "\(month.year)" : "\(month.year)-\(month.month)")
            .transition(.opacity)
        }
        .animation(.easeInOut(duration: 0.15), value: navigator.offset)
        .animation(.easeInOut(duration: 0.15), value: navigator.mode)
        .frame(minWidth: 620, minHeight: 500)
        .background(Color(nsColor: .textBackgroundColor))
        .onTrackpadSwipe { navigator.move(by: $0) }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("View", selection: Bindable(navigator).mode) {
                    Text("Month").tag(CalendarMode.month)
                    Text("Year").tag(CalendarMode.year)
                }
                .pickerStyle(.segmented)
            }
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Previous", systemImage: "chevron.left") { navigator.move(by: -1) }
                Button("Today") { navigator.goToToday() }
                Button("Next", systemImage: "chevron.right") { navigator.move(by: 1) }
            }
            if #available(macOS 26.0, *) {
                ToolbarSpacer(.fixed, placement: .primaryAction)
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Widget", systemImage: "info.circle") { showsWidgetInfo = true }
                    .popover(isPresented: $showsWidgetInfo, arrowEdge: .bottom) { WidgetInfoView() }
            }
        }
        .onChange(of: scenePhase) { navigator.refreshToday() }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            navigator.refreshToday()
        }
    }
}

/// Twelve small months. A click on one opens it.
private struct YearView: View {
    let navigator: CalendarNavigator
    let engine: CalendarGridEngine

    var body: some View {
        let year = engine.year(offset: navigator.offset, today: navigator.today)

        Grid(horizontalSpacing: 26, verticalSpacing: 14) {
            ForEach(0..<3, id: \.self) { row in
                GridRow {
                    ForEach(0..<4, id: \.self) { column in
                        let index = row * 4 + column
                        if index < year.months.count {
                            Button {
                                navigator.showMonth(offset: year.firstOffset + index)
                            } label: {
                                MonthView(month: year.months[index], weekdaySymbols: engine.weekdaySymbols, style: .year)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(year.months[index].referenceDate, format: .dateTime.month(.wide).year()))
                        }
                    }
                }
            }
        }
        .padding([.horizontal, .bottom], 16)
    }
}

private struct LargeMonthView: View {
    let month: CalendarMonth
    let engine: CalendarGridEngine

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(engine.shortWeekdaySymbols.indices, id: \.self) { index in
                    Text(engine.shortWeekdaySymbols[index])
                        .foregroundStyle(.secondary)
                        .padding(.trailing, 10)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .padding(.bottom, 6)
            .accessibilityHidden(true)

            ForEach(0..<month.days.count / 7, id: \.self) { week in
                Divider()
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { column in
                        if column > 0 { Divider() }
                        LargeDayCell(date: engine.date(ofCell: week * 7 + column, in: month),
                                     day: month.days[week * 7 + column],
                                     isWeekend: engine.isWeekend(column: column, in: month))
                    }
                }
            }
        }
    }
}

private struct LargeDayCell: View {
    let date: Date
    /// `nil` for the days of the previous and next month that fill the grid.
    let day: CalendarDay?
    let isWeekend: Bool

    var body: some View {
        // The clear color sets the size, so every column is equally wide.
        Color.clear
            .background(isWeekend ? AnyShapeStyle(.fill.quinary) : AnyShapeStyle(.clear))
            .overlay(alignment: .topTrailing) {
                VStack(alignment: .trailing, spacing: 4) {
                    number
                    // PHASE 2 (EventKit): show event titles here instead of dots.
                    HStack(spacing: 3) {
                        ForEach((day?.events ?? []).prefix(3)) { event in
                            Circle()
                                .fill(Color(hex: event.colorHex) ?? .secondary)
                                .frame(width: 6, height: 6)
                        }
                    }
                    .padding(.trailing, 5)
                }
                .padding(5)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).day().month(.wide).year()))
            .accessibilityAddTraits(day?.isToday == true ? .isSelected : [])
    }

    private var number: some View {
        let isToday = day?.isToday == true
        return Text(date, format: .dateTime.day())
            .font(.title3.weight(isToday ? .semibold : .regular))
            .monospacedDigit()
            .foregroundStyle(isToday ? AnyShapeStyle(.white)
                : day == nil ? AnyShapeStyle(.tertiary)
                : isWeekend ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
            .frame(minWidth: 28, minHeight: 28)
            .background(isToday ? Color.calendarHighlight : .clear, in: .circle)
    }
}
