import XCTest
@testable import AIMonitor

final class ChartFormattersTests: XCTestCase {

    // MARK: - formatCurrency

    func testFormatCurrency_largeValue() {
        XCTAssertEqual(ChartFormatters.formatCurrency(1500.0), "$1500")
    }

    func testFormatCurrency_mediumValue() {
        XCTAssertEqual(ChartFormatters.formatCurrency(42.17), "$42.17")
    }

    func testFormatCurrency_oneExact() {
        XCTAssertEqual(ChartFormatters.formatCurrency(1.0), "$1.00")
    }

    func testFormatCurrency_smallValue() {
        XCTAssertEqual(ChartFormatters.formatCurrency(0.0042), "$0.0042")
    }

    func testFormatCurrency_zero() {
        XCTAssertEqual(ChartFormatters.formatCurrency(0.0), "$0.0000")
    }

    func testFormatCurrency_boundary_999() {
        XCTAssertEqual(ChartFormatters.formatCurrency(999.99), "$999.99")
    }

    func testFormatCurrency_boundary_1000() {
        XCTAssertEqual(ChartFormatters.formatCurrency(1000.0), "$1000")
    }

    // MARK: - formatTokens

    func testFormatTokens_millions() {
        XCTAssertEqual(ChartFormatters.formatTokens(1_500_000), "1.5M")
    }

    func testFormatTokens_thousands() {
        XCTAssertEqual(ChartFormatters.formatTokens(42_500), "42.5K")
    }

    func testFormatTokens_small() {
        XCTAssertEqual(ChartFormatters.formatTokens(500), "500")
    }

    func testFormatTokens_zero() {
        XCTAssertEqual(ChartFormatters.formatTokens(0), "0")
    }

    func testFormatTokens_exactMillion() {
        XCTAssertEqual(ChartFormatters.formatTokens(1_000_000), "1.0M")
    }

    func testFormatTokens_exactThousand() {
        XCTAssertEqual(ChartFormatters.formatTokens(1_000), "1.0K")
    }

    // MARK: - formatCompactNumber

    func testFormatCompactNumber_millions() {
        XCTAssertEqual(ChartFormatters.formatCompactNumber(2_300_000), "2.3M")
    }

    func testFormatCompactNumber_thousands() {
        XCTAssertEqual(ChartFormatters.formatCompactNumber(8_400), "8.4K")
    }

    func testFormatCompactNumber_small() {
        XCTAssertEqual(ChartFormatters.formatCompactNumber(847), "847")
    }

    func testFormatCompactNumber_zero() {
        XCTAssertEqual(ChartFormatters.formatCompactNumber(0), "0")
    }
}
