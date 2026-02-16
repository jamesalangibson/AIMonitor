import Foundation
import GRDB

struct ProviderAccount: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: Int64?
    var providerType: String
    var displayName: String
    var keychainReference: String
    var isActive: Bool
    var createdAt: Date
    var updatedAt: Date

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}

struct UsageRecord: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: Int64?
    var accountId: Int64
    var externalRequestId: String
    var timestamp: Date
    var model: String
    var sku: String?
    var inputTokens: Int
    var outputTokens: Int
    var amountUSD: Double
    var pricePerUnit: Double?
    var unit: String?

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }

    static let persistenceConflictPolicy = PersistenceConflictPolicy(
        insert: .ignore,
        update: .replace
    )
}

struct BalanceSnapshot: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: Int64?
    var accountId: Int64
    var timestamp: Date
    var balanceUSD: Double?
    var balanceDiem: Double?
    var dailySpendDiem: Double?

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}

struct RateLimitSnapshot: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: Int64?
    var accountId: Int64
    var timestamp: Date
    var model: String
    var requestsPerMinute: Int?
    var tokensPerMinute: Int?
    var requestsPerDay: Int?
    var tokensPerDay: Int?

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}

struct ModelPricing: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: Int64?
    var providerType: String
    var model: String
    var inputPricePerMillion: Double?
    var outputPricePerMillion: Double?
    var updatedAt: Date

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }

    static let persistenceConflictPolicy = PersistenceConflictPolicy(
        insert: .replace,
        update: .replace
    )
}
