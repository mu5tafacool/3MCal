import Foundation

/// Sent by the widget when a month is clicked, e.g. threemonthcalendar://month/2027/1
enum AppLink {
    static let scheme = "threemonthcalendar"

    static func month(year: Int, month: Int) -> URL {
        URL(string: "\(scheme)://month/\(year)/\(month)")!
    }

    static func parseMonth(_ url: URL) -> (year: Int, month: Int)? {
        let parts = url.pathComponents.compactMap(Int.init)
        guard url.scheme == scheme, url.host() == "month", parts.count == 2,
              (1...9999).contains(parts[0]), (1...12).contains(parts[1]) else { return nil }
        return (parts[0], parts[1])
    }
}
