import XCTest
@testable import AIMonitor

final class DomainModelTests: XCTestCase {

    // MARK: - DailySummary

    func testDailySummary_totalTokens() {
        let summary = DailySummary(
            date: Date(),
            dateString: "2025-01-15",
            totalSpendUSD: 3.84,
            totalRequests: 847,
            totalInputTokens: 800_000,
            totalOutputTokens: 400_000
        )
        XCTAssertEqual(summary.totalTokens, 1_200_000)
    }

    func testDailySummary_id_isDateString() {
        let summary = DailySummary(
            date: Date(),
            dateString: "2025-01-15",
            totalSpendUSD: 0,
            totalRequests: 0,
            totalInputTokens: 0,
            totalOutputTokens: 0
        )
        XCTAssertEqual(summary.id, "2025-01-15")
    }

    // MARK: - ModelSummary

    func testModelSummary_totalTokens() {
        let summary = ModelSummary(
            model: "qwen3-vl-235b-a22b",
            totalSpendUSD: 1.50,
            totalRequests: 100,
            totalInputTokens: 500_000,
            totalOutputTokens: 250_000
        )
        XCTAssertEqual(summary.totalTokens, 750_000)
    }

    func testModelSummary_displayName_simple() {
        let summary = ModelSummary(
            model: "qwen3-vl-235b",
            totalSpendUSD: 0,
            totalRequests: 0,
            totalInputTokens: 0,
            totalOutputTokens: 0
        )
        XCTAssertEqual(summary.displayName, "qwen3-vl-235b")
    }

    func testModelSummary_displayName_withSlash() {
        let summary = ModelSummary(
            model: "venice/qwen3-vl-235b",
            totalSpendUSD: 0,
            totalRequests: 0,
            totalInputTokens: 0,
            totalOutputTokens: 0
        )
        XCTAssertEqual(summary.displayName, "qwen3-vl-235b")
    }

    func testModelSummary_id_isModel() {
        let summary = ModelSummary(
            model: "test-model",
            totalSpendUSD: 0,
            totalRequests: 0,
            totalInputTokens: 0,
            totalOutputTokens: 0
        )
        XCTAssertEqual(summary.id, "test-model")
    }

    // MARK: - CurrentBalance

    func testCurrentBalance_empty() {
        let balance = CurrentBalance.empty
        XCTAssertNil(balance.balanceUSD)
        XCTAssertNil(balance.balanceDiem)
        XCTAssertNil(balance.dailySpendUSD)
        XCTAssertNil(balance.dailySpendDiem)
        XCTAssertEqual(balance.todayRequests, 0)
        XCTAssertEqual(balance.todayTokens, 0)
        XCTAssertNil(balance.lastUpdated)
    }

    func testCurrentBalance_withValues() {
        let now = Date()
        let balance = CurrentBalance(
            balanceUSD: 42.17,
            balanceDiem: 128.5,
            dailySpendUSD: 3.84,
            dailySpendDiem: 4.04,
            todayRequests: 847,
            todayTokens: 1_200_000,
            lastUpdated: now
        )
        XCTAssertEqual(balance.balanceUSD, 42.17)
        XCTAssertEqual(balance.balanceDiem, 128.5)
        XCTAssertEqual(balance.dailySpendUSD, 3.84)
        XCTAssertEqual(balance.dailySpendDiem, 4.04)
        XCTAssertEqual(balance.todayRequests, 847)
        XCTAssertEqual(balance.todayTokens, 1_200_000)
        XCTAssertEqual(balance.lastUpdated, now)
    }
}
