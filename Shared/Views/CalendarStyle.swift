import SwiftUI

/// Sizes for one widget family.
struct CalendarStyle {
    let titleSize: CGFloat
    let weekdaySize: CGFloat
    let daySize: CGFloat
    let badgeSize: CGFloat
    let dotSize: CGFloat
    let maxDots: Int
    let monthSpacing: CGFloat
    let padding: CGFloat

    /// Medium widget: three months in the width of two small widgets.
    static let compact = CalendarStyle(
        titleSize: 10, weekdaySize: 8, daySize: 9, badgeSize: 14.5,
        dotSize: 2, maxDots: 1, monthSpacing: 14, padding: 10
    )

    /// One of twelve months in the app's year view.
    static let year = CalendarStyle(
        titleSize: 13, weekdaySize: 9, daySize: 10.5, badgeSize: 16.5,
        dotSize: 2, maxDots: 1, monthSpacing: 0, padding: 0
    )

    /// Extra large widget.
    static let spacious = CalendarStyle(
        titleSize: 17, weekdaySize: 12, daySize: 16, badgeSize: 27,
        dotSize: 3.5, maxDots: 3, monthSpacing: 32, padding: 22
    )
}
