import XCTest
@testable import AIMonitor

final class TimeRangeTests: XCTestCase {

    func testAllCases() {
        let cases = TimeRange.allCases
        XCTAssertEqual(cases.count, 4)
        XCTAssertEqual(cases.map(\.rawValue), ["24h", "7d", "30d", "90d"])
    }

    func testId_isRawValue() {
        XCTAssertEqual(TimeRange.day.id, "24h")
        XCTAssertEqual(TimeRange.week.id, "7d")
        XCTAssertEqual(TimeRange.month.id, "30d")
        XCTAssertEqual(TimeRange.quarter.id, "90d")
    }

    func testStartDate_day_is24HoursAgo() {
        let range = TimeRange.day
        let expected = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        let diff = abs(range.startDate.timeIntervalSince(expected))
        XCTAssertLessThan(diff, 1.0, "Day range should be ~24h ago")
    }

    func testStartDate_week_is7DaysAgo() {
        let range = TimeRange.week
        let expected = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        let diff = abs(range.startDate.timeIntervalSince(expected))
        XCTAssertLessThan(diff, 1.0, "Week range should be ~7 days ago")
    }

    func testStartDate_month_is30DaysAgo() {
        let range = TimeRange.month
        let expected = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        let diff = abs(range.startDate.timeIntervalSince(expected))
        XCTAssertLessThan(diff, 1.0, "Month range should be ~30 days ago")
    }

    func testStartDate_quarter_is90DaysAgo() {
        let range = TimeRange.quarter
        let expected = Calendar.current.date(byAdding: .day, value: -90, to: Date())!
        let diff = abs(range.startDate.timeIntervalSince(expected))
        XCTAssertLessThan(diff, 1.0, "Quarter range should be ~90 days ago")
    }

    func testStartDate_isInThePast() {
        for range in TimeRange.allCases {
            XCTAssertLessThan(range.startDate, Date(), "\(range.rawValue) start date should be in the past")
        }
    }
}
