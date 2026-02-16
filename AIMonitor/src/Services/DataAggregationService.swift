import Foundation
import GRDB

final class DataAggregationService: Sendable {
    private let dbManager: DatabaseManager

    init(dbManager: DatabaseManager) {
        self.dbManager = dbManager
    }

    // MARK: - Daily Summaries

    func dailySummaries(
        accountIds: [Int64]? = nil,
        since: Date,
        until: Date = Date()
    ) throws -> [DailySummary] {
        try dbManager.dbPool.read { db in
            var sql = """
                SELECT
                    DATE(timestamp) as dateStr,
                    SUM(amountUSD) as totalSpend,
                    COUNT(*) as totalRequests,
                    SUM(inputTokens) as totalInput,
                    SUM(outputTokens) as totalOutput
                FROM usageRecord
                WHERE timestamp >= ? AND timestamp <= ?
                """
            var arguments: [DatabaseValueConvertible] = [since, until]

            if let accountIds, !accountIds.isEmpty {
                let placeholders = accountIds.map { _ in "?" }.joined(separator: ", ")
                sql += " AND accountId IN (\(placeholders))"
                arguments.append(contentsOf: accountIds)
            }

            sql += " GROUP BY DATE(timestamp) ORDER BY dateStr ASC"

            let rows = try Row.fetchAll(db, sql: sql, arguments: StatementArguments(arguments))

            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd"

            return rows.compactMap { row -> DailySummary? in
                guard let dateStr: String = row["dateStr"],
                      let date = dateFormatter.date(from: dateStr) else {
                    return nil
                }
                return DailySummary(
                    date: date,
                    dateString: dateStr,
                    totalSpendUSD: row["totalSpend"] ?? 0,
                    totalRequests: row["totalRequests"] ?? 0,
                    totalInputTokens: row["totalInput"] ?? 0,
                    totalOutputTokens: row["totalOutput"] ?? 0
                )
            }
        }
    }

    // MARK: - Model Summaries

    func modelSummaries(
        accountIds: [Int64]? = nil,
        since: Date,
        until: Date = Date(),
        topN: Int = 6
    ) throws -> [ModelSummary] {
        try dbManager.dbPool.read { db in
            var sql = """
                SELECT
                    model,
                    SUM(amountUSD) as totalSpend,
                    COUNT(*) as totalRequests,
                    SUM(inputTokens) as totalInput,
                    SUM(outputTokens) as totalOutput
                FROM usageRecord
                WHERE timestamp >= ? AND timestamp <= ?
                """
            var arguments: [DatabaseValueConvertible] = [since, until]

            if let accountIds, !accountIds.isEmpty {
                let placeholders = accountIds.map { _ in "?" }.joined(separator: ", ")
                sql += " AND accountId IN (\(placeholders))"
                arguments.append(contentsOf: accountIds)
            }

            sql += " GROUP BY model ORDER BY totalSpend DESC LIMIT ?"
            arguments.append(topN)

            let rows = try Row.fetchAll(db, sql: sql, arguments: StatementArguments(arguments))

            return rows.map { row in
                ModelSummary(
                    model: row["model"] ?? "unknown",
                    totalSpendUSD: row["totalSpend"] ?? 0,
                    totalRequests: row["totalRequests"] ?? 0,
                    totalInputTokens: row["totalInput"] ?? 0,
                    totalOutputTokens: row["totalOutput"] ?? 0
                )
            }
        }
    }

    // MARK: - Current Balance

    func currentBalance(accountIds: [Int64]? = nil) throws -> CurrentBalance {
        try dbManager.dbPool.read { db in
            // Get latest balance snapshot
            var balanceSQL = """
                SELECT * FROM balanceSnapshot
                """
            var balanceArgs: [DatabaseValueConvertible] = []

            if let accountIds, !accountIds.isEmpty {
                let placeholders = accountIds.map { _ in "?" }.joined(separator: ", ")
                balanceSQL += " WHERE accountId IN (\(placeholders))"
                balanceArgs.append(contentsOf: accountIds)
            }

            balanceSQL += " ORDER BY timestamp DESC LIMIT 1"

            let balanceRow = try Row.fetchOne(db, sql: balanceSQL, arguments: StatementArguments(balanceArgs))

            // Get today's stats from usage records
            let today = Calendar.current.startOfDay(for: Date())
            var todaySQL = """
                SELECT
                    COUNT(*) as reqCount,
                    COALESCE(SUM(inputTokens + outputTokens), 0) as tokenCount,
                    COALESCE(SUM(amountUSD), 0) as todaySpend
                FROM usageRecord
                WHERE timestamp >= ?
                """
            var todayArgs: [DatabaseValueConvertible] = [today]

            if let accountIds, !accountIds.isEmpty {
                let placeholders = accountIds.map { _ in "?" }.joined(separator: ", ")
                todaySQL += " AND accountId IN (\(placeholders))"
                todayArgs.append(contentsOf: accountIds)
            }

            let todayRow = try Row.fetchOne(db, sql: todaySQL, arguments: StatementArguments(todayArgs))

            // Today's USD spend from usage records
            let dailySpendUSD: Double? = {
                let spend: Double? = todayRow?["todaySpend"]
                return (spend ?? 0) > 0 ? spend : nil
            }()

            // DIEM spend from balance snapshot (epoch allocation minus remaining)
            let dailySpendDiem: Double? = balanceRow?["dailySpendDiem"]

            return CurrentBalance(
                balanceUSD: balanceRow?["balanceUSD"],
                balanceDiem: balanceRow?["balanceDiem"],
                dailySpendUSD: dailySpendUSD,
                dailySpendDiem: dailySpendDiem,
                todayRequests: todayRow?["reqCount"] ?? 0,
                todayTokens: todayRow?["tokenCount"] ?? 0,
                lastUpdated: balanceRow?["timestamp"]
            )
        }
    }

    // MARK: - Latest Usage Timestamp

    func latestUsageTimestamp(accountId: Int64) throws -> Date? {
        try dbManager.dbPool.read { db in
            let row = try Row.fetchOne(
                db,
                sql: "SELECT MAX(timestamp) as latest FROM usageRecord WHERE accountId = ?",
                arguments: [accountId]
            )
            return row?["latest"]
        }
    }

    // MARK: - Account Operations

    func allActiveAccounts() throws -> [ProviderAccount] {
        try dbManager.dbPool.read { db in
            try ProviderAccount
                .filter(Column("isActive") == true)
                .fetchAll(db)
        }
    }

    func createAccount(_ account: inout ProviderAccount) throws {
        try dbManager.dbPool.write { db in
            try account.insert(db)
        }
    }

    func deleteAccount(id: Int64) throws {
        try dbManager.dbPool.write { db in
            _ = try ProviderAccount.deleteOne(db, id: id)
        }
    }

    // MARK: - Store Data

    func storeUsageRecords(_ records: [UsageRecord]) throws {
        guard !records.isEmpty else { return }
        try dbManager.dbPool.write { db in
            for record in records {
                try record.insert(db)
            }
        }
    }

    func storeBalanceSnapshot(_ snapshot: inout BalanceSnapshot) throws {
        try dbManager.dbPool.write { db in
            try snapshot.insert(db)
        }
    }

    func storeRateLimits(_ snapshots: [RateLimitSnapshot]) throws {
        guard !snapshots.isEmpty else { return }
        try dbManager.dbPool.write { db in
            for snapshot in snapshots {
                try snapshot.insert(db)
            }
        }
    }
}
