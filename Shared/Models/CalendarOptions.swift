import Foundation

enum MonthLayout: String, CaseIterable, Sendable {
    case prevCurrentNext
    case currentAndNextTwo

    var offsets: [Int] {
        switch self {
        case .prevCurrentNext: [-1, 0, 1]
        case .currentAndNextTwo: [0, 1, 2]
        }
    }
}

enum WeekStart: String, CaseIterable, Sendable {
    case system
    case monday
    case sunday

    /// `Calendar.firstWeekday` value (1 = Sunday, 2 = Monday); `nil` keeps the system setting.
    var firstWeekday: Int? {
        switch self {
        case .system: nil
        case .monday: 2
        case .sunday: 1
        }
    }
}
