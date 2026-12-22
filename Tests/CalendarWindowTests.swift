import XCTest

@MainActor
final class CalendarWindowTests: XCTestCase {
    // MARK: Navigation

    func testMoveDependsOnMode() {
        let navigator = CalendarNavigator()
        navigator.move(by: 1)
        XCTAssertEqual(navigator.offset, 1)
        navigator.mode = .year
        navigator.move(by: -1)
        XCTAssertEqual(navigator.offset, -11)
        navigator.showMonth(offset: 5)
        XCTAssertEqual(navigator.offset, 5)
        XCTAssertEqual(navigator.mode, .month)
        navigator.goToToday()
        XCTAssertEqual(navigator.offset, 0)
    }

    func testNewMonthKeepsTheMonthOnScreen() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        let december = calendar.date(from: DateComponents(year: 2026, month: 12, day: 31))!
        let january = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1))!
        let navigator = CalendarNavigator(today: december)
        navigator.move(by: 2) // February 2027
        navigator.refreshToday(now: january, calendar: calendar)
        XCTAssertEqual(navigator.offset, 1)
        XCTAssertEqual(navigator.today, january)
    }

    // MARK: Trackpad

    func testSwipeDirections() {
        let swipes: [(x: CGFloat, y: CGFloat, step: Int)] = [(-60, 5, 1), (60, 5, -1), (5, -60, 1), (5, 60, -1)]
        for swipe in swipes {
            var tracker = SwipeTracker()
            XCTAssertEqual(tracker.add(deltaX: swipe.x, deltaY: swipe.y, begins: true), swipe.step)
        }
    }

    func testOneStepPerSwipe() {
        var tracker = SwipeTracker()
        var steps = (0..<30).compactMap { tracker.add(deltaX: -10, deltaY: 0, begins: $0 == 0) }
        XCTAssertEqual(steps, [1])
        steps = (0..<30).compactMap { tracker.add(deltaX: 10, deltaY: 0, begins: $0 == 0) }
        XCTAssertEqual(steps, [-1])
    }

    func testSmallMovementDoesNothing() {
        var tracker = SwipeTracker()
        XCTAssertNil(tracker.add(deltaX: -20, deltaY: 0, begins: true))
        XCTAssertNil(tracker.add(deltaX: 15, deltaY: 0, begins: false))
    }
}
