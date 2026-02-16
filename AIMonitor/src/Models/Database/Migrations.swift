import Foundation
import GRDB

struct AppMigrations {
    static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()

        #if DEBUG
        migrator.eraseDatabaseOnSchemaChange = true
        #endif

        migrator.registerMigration("v1_createTables") { db in
            try db.create(table: "providerAccount") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("providerType", .text).notNull()
                t.column("displayName", .text).notNull()
                t.column("keychainReference", .text).notNull().unique()
                t.column("isActive", .boolean).notNull().defaults(to: true)
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
            }

            try db.create(table: "usageRecord") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("accountId", .integer).notNull()
                    .references("providerAccount", onDelete: .cascade)
                t.column("externalRequestId", .text).notNull()
                t.column("timestamp", .datetime).notNull()
                t.column("model", .text).notNull()
                t.column("sku", .text)
                t.column("inputTokens", .integer).notNull().defaults(to: 0)
                t.column("outputTokens", .integer).notNull().defaults(to: 0)
                t.column("amountUSD", .double).notNull().defaults(to: 0)
                t.column("pricePerUnit", .double)
                t.column("unit", .text)
                t.uniqueKey(["accountId", "externalRequestId"])
            }

            try db.create(index: "idx_usageRecord_timestamp", on: "usageRecord", columns: ["timestamp"])
            try db.create(index: "idx_usageRecord_model", on: "usageRecord", columns: ["model"])
            try db.create(index: "idx_usageRecord_accountId_timestamp", on: "usageRecord", columns: ["accountId", "timestamp"])

            try db.create(table: "balanceSnapshot") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("accountId", .integer).notNull()
                    .references("providerAccount", onDelete: .cascade)
                t.column("timestamp", .datetime).notNull()
                t.column("balanceUSD", .double)
                t.column("balanceDiem", .double)
                t.column("dailySpendDiem", .double)
            }

            try db.create(index: "idx_balanceSnapshot_accountId_timestamp", on: "balanceSnapshot", columns: ["accountId", "timestamp"])

            try db.create(table: "rateLimitSnapshot") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("accountId", .integer).notNull()
                    .references("providerAccount", onDelete: .cascade)
                t.column("timestamp", .datetime).notNull()
                t.column("model", .text).notNull()
                t.column("requestsPerMinute", .integer)
                t.column("tokensPerMinute", .integer)
                t.column("requestsPerDay", .integer)
                t.column("tokensPerDay", .integer)
            }

            try db.create(table: "modelPricing") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("providerType", .text).notNull()
                t.column("model", .text).notNull()
                t.column("inputPricePerMillion", .double)
                t.column("outputPricePerMillion", .double)
                t.column("updatedAt", .datetime).notNull()
                t.uniqueKey(["providerType", "model"])
            }
        }

        return migrator
    }
}
