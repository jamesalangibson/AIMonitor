import Foundation

// MARK: - /api/v1/billing/usage response

struct VeniceUsageResponse: Codable, Sendable {
    let data: [VeniceUsageItem]
    let pagination: VenicePagination?
    let warningMessage: String?
}

struct VeniceUsageItem: Codable, Sendable {
    let amount: Double?
    let currency: String?
    let inferenceDetails: VeniceInferenceDetails?
    let notes: String?
    let pricePerUnitUsd: Double?
    let sku: String?
    let timestamp: String
    let units: Double?
}

struct VeniceInferenceDetails: Codable, Sendable {
    let completionTokens: Int?
    let inferenceExecutionTime: Int?
    let promptTokens: Int?
    let requestId: String?
}

struct VenicePagination: Codable, Sendable {
    let limit: Int?
    let page: Int?
    let total: Int?
    let totalPages: Int?
}

// MARK: - /api/v1/billing/balance response

struct VeniceBalanceResponse: Codable, Sendable {
    let canConsume: Bool?
    let consumptionCurrency: String?
    let balances: VeniceBalances?
    let diemEpochAllocation: Double?
}

struct VeniceBalances: Codable, Sendable {
    let diem: Double?
    let usd: Double?
}

// MARK: - /api/v1/api_keys/rate_limits response

struct VeniceRateLimitsResponse: Codable, Sendable {
    let data: VeniceRateLimitsData?
}

struct VeniceRateLimitsData: Codable, Sendable {
    let accessPermitted: Bool?
    let apiTier: VeniceAPITier?
    let balances: [String: Double]?
    let keyExpiration: String?
    let nextEpochBegins: String?
    let rateLimits: [VeniceModelRateLimit]?
}

struct VeniceAPITier: Codable, Sendable {
    let id: String?
    let isCharged: Bool?
}

struct VeniceModelRateLimit: Codable, Sendable {
    let apiModelId: String?
    let rateLimits: [VeniceRateLimitEntry]?
}

struct VeniceRateLimitEntry: Codable, Sendable {
    let amount: Int?
    let type: String? // "RPM", "TPM", "RPD"
}

// MARK: - Error

struct VeniceAPIError: Codable, Sendable {
    let error: VeniceErrorDetail?
    let message: String?
}

struct VeniceErrorDetail: Codable, Sendable {
    let message: String?
    let type: String?
    let code: String?
}
