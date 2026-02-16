import XCTest
import GRDB
@testable import AIMonitor

final class DataAggregationServiceTests: XCTestCase {

    private var dbManager: DatabaseManager!
    private var service: DataAggregationService!

    override func setUp() async throws {
        dbManager = try DatabaseManager(inMemory: true)
        service = DataAggregationService(dbManager: dbManager)
    }

    // MARK: - Account CRUD

    func testCreateAccount_assignsId() throws {
        var account = makeAccount(displayName: "Test Account")
        try service.createAccount(&account)
        XCTAssertNotNil(account.id)
    }

    func testAllActiveAccounts_returnsOnlyActive() throws {
        var active = makeAccount(displayName: "Active", isActive: true)
        var inactive = makeAccount(displayName: "Inactive", isActive: false)
        try service.createAccount(&active)
        try service.createAccount(&inactive)

        let accounts = try service.allActiveAccounts()
        XCTAssertEqual(accounts.count, 1)
        XCTAssertEqual(accounts[0].displayName, "Active")
    }

    func testDeleteAccount_removesIt() throws {
        var account = makeAccount(displayName: "ToDelete")
        try service.createAccount(&account)
        let id = account.id!

        try service.deleteAccount(id: id)
        let accounts = try service.allActiveAccounts()
        XCTAssertTrue(accounts.isEmpty)
    }

    // MARK: - Usage Records

    func testStoreUsageRecords_insertsRecords() throws {
        let accountId = try createAccountAndReturnId()
        let records = [
            makeUsageRecord(accountId: accountId, requestId: "req1", model: "modelA", amount: 0.05),
            makeUsageRecord(accountId: accountId, requestId: "req2", model: "modelA", amount: 0.03),
        ]
        try service.storeUsageRecords(records)

        let summaries = try service.modelSummaries(
            since: Date.distantPast
        )
        XCTAssertEqual(summaries.count, 1)
        XCTAssertEqual(summaries[0].model, "modelA")
        XCTAssertEqual(summaries[0].totalSpendUSD, 0.08, accuracy: 0.001)
    }

    func testStoreUsageRecords_deduplicates() throws {
        let accountId = try createAccountAndReturnId()
        let record = makeUsageRecord(accountId: accountId, requestId: "dup-req", model: "modelA", amount: 0.05)

        try service.storeUsageRecords([record])
        try service.storeUsageRecords([record]) // insert again - should be ignored

        let summaries = try service.modelSummaries(since: Date.distantPast)
        XCTAssertEqual(summaries[0].totalRequests, 1)
    }

    func testStoreUsageRecords_empty_doesNothing() throws {
        XCTAssertNoThrow(try service.storeUsageRecords([]))
    }

    // MARK: - Daily Summaries

    func testDailySummaries_groupsByDate() throws {
        let accountId = try createAccountAndReturnId()
        let day1 = date(2025, 1, 15, 10, 0)
        let day1b = date(2025, 1, 15, 14, 0)
        let day2 = date(2025, 1, 16, 10, 0)

        try service.storeUsageRecords([
            makeUsageRecord(accountId: accountId, requestId: "r1", model: "m", amount: 1.0, timestamp: day1),
            makeUsageRecord(accountId: accountId, requestId: "r2", model: "m", amount: 2.0, timestamp: day1b),
            makeUsageRecord(accountId: accountId, requestId: "r3", model: "m", amount: 3.0, timestamp: day2),
        ])

        let summaries = try service.dailySummaries(since: date(2025, 1, 1))
        XCTAssertEqual(summaries.count, 2)
        XCTAssertEqual(summaries[0].totalSpendUSD, 3.0, accuracy: 0.001) // day1: 1+2
        XCTAssertEqual(summaries[0].totalRequests, 2)
        XCTAssertEqual(summaries[1].totalSpendUSD, 3.0, accuracy: 0.001) // day2: 3
        XCTAssertEqual(summaries[1].totalRequests, 1)
    }

    func testDailySummaries_filtersByDateRange() throws {
        let accountId = try createAccountAndReturnId()
        try service.storeUsageRecords([
            makeUsageRecord(accountId: accountId, requestId: "old", model: "m", amount: 1.0, timestamp: date(2024, 6, 1)),
            makeUsageRecord(accountId: accountId, requestId: "new", model: "m", amount: 2.0, timestamp: date(2025, 1, 15)),
        ])

        let summaries = try service.dailySummaries(since: date(2025, 1, 1))
        XCTAssertEqual(summaries.count, 1)
        XCTAssertEqual(summaries[0].totalSpendUSD, 2.0, accuracy: 0.001)
    }

    func testDailySummaries_filtersByAccount() throws {
        let accountId1 = try createAccountAndReturnId(name: "Acc1")
        let accountId2 = try createAccountAndReturnId(name: "Acc2")
        let ts = date(2025, 1, 15)

        try service.storeUsageRecords([
            makeUsageRecord(accountId: accountId1, requestId: "a1", model: "m", amount: 1.0, timestamp: ts),
            makeUsageRecord(accountId: accountId2, requestId: "a2", model: "m", amount: 5.0, timestamp: ts),
        ])

        let summaries = try service.dailySummaries(accountIds: [accountId1], since: date(2025, 1, 1))
        XCTAssertEqual(summaries.count, 1)
        XCTAssertEqual(summaries[0].totalSpendUSD, 1.0, accuracy: 0.001)
    }

    // MARK: - Model Summaries

    func testModelSummaries_groupsByModel() throws {
        let accountId = try createAccountAndReturnId()
        let ts = date(2025, 1, 15)

        try service.storeUsageRecords([
            makeUsageRecord(accountId: accountId, requestId: "r1", model: "modelA", amount: 1.0, timestamp: ts, inputTokens: 100, outputTokens: 50),
            makeUsageRecord(accountId: accountId, requestId: "r2", model: "modelA", amount: 2.0, timestamp: ts, inputTokens: 200, outputTokens: 100),
            makeUsageRecord(accountId: accountId, requestId: "r3", model: "modelB", amount: 0.5, timestamp: ts, inputTokens: 50, outputTokens: 25),
        ])

        let summaries = try service.modelSummaries(since: date(2025, 1, 1))
        XCTAssertEqual(summaries.count, 2)
        // Ordered by totalSpend DESC
        XCTAssertEqual(summaries[0].model, "modelA")
        XCTAssertEqual(summaries[0].totalSpendUSD, 3.0, accuracy: 0.001)
        XCTAssertEqual(summaries[0].totalInputTokens, 300)
        XCTAssertEqual(summaries[0].totalOutputTokens, 150)
        XCTAssertEqual(summaries[1].model, "modelB")
    }

    func testModelSummaries_respectsTopN() throws {
        let accountId = try createAccountAndReturnId()
        let ts = date(2025, 1, 15)

        for i in 0..<10 {
            try service.storeUsageRecords([
                makeUsageRecord(accountId: accountId, requestId: "r\(i)", model: "model\(i)", amount: Double(i), timestamp: ts),
            ])
        }

        let summaries = try service.modelSummaries(since: date(2025, 1, 1), topN: 3)
        XCTAssertEqual(summaries.count, 3)
    }

    // MARK: - Balance Snapshots

    func testStoreBalanceSnapshot_andRetrieve() throws {
        let accountId = try createAccountAndReturnId()
        var snapshot = BalanceSnapshot(
            accountId: accountId,
            timestamp: Date(),
            balanceUSD: 42.17,
            balanceDiem: 128.5,
            dailySpendDiem: 3.84
        )
        try service.storeBalanceSnapshot(&snapshot)

        let balance = try service.currentBalance()
        XCTAssertEqual(balance.balanceUSD, 42.17)
        XCTAssertEqual(balance.balanceDiem, 128.5)
    }

    func testCurrentBalance_returnsLatestSnapshot() throws {
        let accountId = try createAccountAndReturnId()
        var old = BalanceSnapshot(
            accountId: accountId,
            timestamp: date(2025, 1, 14),
            balanceUSD: 50.0,
            balanceDiem: nil,
            dailySpendDiem: nil
        )
        var new = BalanceSnapshot(
            accountId: accountId,
            timestamp: date(2025, 1, 15),
            balanceUSD: 42.17,
            balanceDiem: nil,
            dailySpendDiem: nil
        )
        try service.storeBalanceSnapshot(&old)
        try service.storeBalanceSnapshot(&new)

        let balance = try service.currentBalance()
        XCTAssertEqual(balance.balanceUSD, 42.17)
    }

    // MARK: - Latest Usage Timestamp

    func testLatestUsageTimestamp_returnsNewest() throws {
        let accountId = try createAccountAndReturnId()
        let ts1 = date(2025, 1, 14)
        let ts2 = date(2025, 1, 15)

        try service.storeUsageRecords([
            makeUsageRecord(accountId: accountId, requestId: "r1", model: "m", amount: 1.0, timestamp: ts1),
            makeUsageRecord(accountId: accountId, requestId: "r2", model: "m", amount: 1.0, timestamp: ts2),
        ])

        let latest = try service.latestUsageTimestamp(accountId: accountId)
        XCTAssertNotNil(latest)
        // Compare with 1 second tolerance due to SQLite date precision
        XCTAssertEqual(latest!.timeIntervalSince1970, ts2.timeIntervalSince1970, accuracy: 1.0)
    }

    func testLatestUsageTimestamp_noRecords_returnsNil() throws {
        let accountId = try createAccountAndReturnId()
        let latest = try service.latestUsageTimestamp(accountId: accountId)
        XCTAssertNil(latest)
    }

    // MARK: - Rate Limits

    func testStoreRateLimits() throws {
        let accountId = try createAccountAndReturnId()
        let snapshots = [
            RateLimitSnapshot(
                accountId: accountId,
                timestamp: Date(),
                model: "qwen3-235b",
                requestsPerMinute: 60,
                tokensPerMinute: 100_000,
                requestsPerDay: 1000,
                tokensPerDay: nil
            ),
        ]
        XCTAssertNoThrow(try service.storeRateLimits(snapshots))
    }

    func testStoreRateLimits_empty_doesNothing() throws {
        XCTAssertNoThrow(try service.storeRateLimits([]))
    }

    // MARK: - Helpers

    private func makeAccount(displayName: String, isActive: Bool = true) -> ProviderAccount {
        ProviderAccount(
            providerType: "venice",
            displayName: displayName,
            keychainReference: "test.\(UUID().uuidString)",
            isActive: isActive,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    private func createAccountAndReturnId(name: String = "Test") throws -> Int64 {
        var account = makeAccount(displayName: name)
        try service.createAccount(&account)
        return account.id!
    }

    private func makeUsageRecord(
        accountId: Int64,
        requestId: String,
        model: String,
        amount: Double,
        timestamp: Date = Date(),
        inputTokens: Int = 0,
        outputTokens: Int = 0
    ) -> UsageRecord {
        UsageRecord(
            accountId: accountId,
            externalRequestId: requestId,
            timestamp: timestamp,
            model: model,
            sku: nil,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            amountUSD: amount,
            pricePerUnit: nil,
            unit: nil
        )
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        components.timeZone = TimeZone(identifier: "UTC")
        return Calendar.current.date(from: components)!
    }
}
