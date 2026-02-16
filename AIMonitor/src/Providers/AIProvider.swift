import Foundation

struct ProviderBalanceInfo: Sendable {
    let balanceUSD: Double?
    let balanceDiem: Double?
    let dailySpendDiem: Double?
}

struct ProviderUsageRecord: Sendable {
    let externalRequestId: String
    let timestamp: Date
    let model: String
    let sku: String?
    let inputTokens: Int
    let outputTokens: Int
    let amountUSD: Double
    let pricePerUnit: Double?
    let unit: String?
}

struct ProviderRateLimitInfo: Sendable {
    let model: String
    let requestsPerMinute: Int?
    let tokensPerMinute: Int?
    let requestsPerDay: Int?
    let tokensPerDay: Int?
}

protocol AIProvider: Sendable {
    static var providerType: String { get }
    static var displayName: String { get }

    func fetchBalance(apiKey: String) async throws -> ProviderBalanceInfo
    func fetchUsageRecords(apiKey: String, since: Date?, page: Int, limit: Int) async throws -> (records: [ProviderUsageRecord], hasMore: Bool)
    func fetchRateLimits(apiKey: String) async throws -> [ProviderRateLimitInfo]
    func validateAPIKey(_ apiKey: String) async throws -> Bool
}
