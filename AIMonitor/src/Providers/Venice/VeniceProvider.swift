import Foundation

struct VeniceProvider: AIProvider {
    static let providerType = "venice"
    static let displayName = "Venice AI"

    private let client = VeniceAPIClient()

    func fetchBalance(apiKey: String) async throws -> ProviderBalanceInfo {
        let response = try await client.fetchBalance(apiKey: apiKey)

        // Calculate DIEM spent this epoch from allocation minus remaining
        let diemSpent: Double?
        if let allocation = response.diemEpochAllocation, let remaining = response.balances?.diem {
            diemSpent = allocation - remaining
        } else {
            diemSpent = nil
        }

        return ProviderBalanceInfo(
            balanceUSD: response.balances?.usd,
            balanceDiem: response.balances?.diem,
            dailySpendDiem: diemSpent
        )
    }

    func fetchUsageRecords(
        apiKey: String,
        since: Date?,
        page: Int,
        limit: Int
    ) async throws -> (records: [ProviderUsageRecord], hasMore: Bool) {
        let response = try await client.fetchUsage(
            apiKey: apiKey,
            since: since,
            page: page,
            limit: limit
        )

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let fallbackFormatter = ISO8601DateFormatter()
        fallbackFormatter.formatOptions = [.withInternetDateTime]

        let records = response.data.compactMap { item -> ProviderUsageRecord? in
            guard let timestamp = dateFormatter.date(from: item.timestamp)
                    ?? fallbackFormatter.date(from: item.timestamp) else {
                return nil
            }

            let sku = item.sku ?? "unknown"

            // Each request produces multiple rows (input, output, cache-write, etc.)
            // with the same requestId. Use sku + requestId as the unique dedup key.
            let baseRequestId = item.inferenceDetails?.requestId ?? item.timestamp
            let externalId = "\(baseRequestId)_\(sku)"

            // Extract model name from SKU by stripping the token-type suffix
            // e.g. "qwen3-vl-235b-a22b-llm-output-mtoken" -> "qwen3-vl-235b-a22b"
            let model = Self.extractModelName(from: sku)

            // Amounts are negative (deductions), take absolute value
            let amount = abs(item.amount ?? 0)

            // Determine input vs output tokens based on SKU type
            let isInput = sku.contains("-input-") || sku.contains("-cache-read-") || sku.contains("-cache-write-")
            let inputTokens = isInput ? (item.inferenceDetails?.promptTokens ?? 0) : 0
            let outputTokens = !isInput ? (item.inferenceDetails?.completionTokens ?? 0) : 0

            return ProviderUsageRecord(
                externalRequestId: externalId,
                timestamp: timestamp,
                model: model,
                sku: sku,
                inputTokens: inputTokens,
                outputTokens: outputTokens,
                amountUSD: amount,
                pricePerUnit: item.pricePerUnitUsd,
                unit: item.units.map { String($0) }
            )
        }

        let hasMore: Bool
        if let pagination = response.pagination,
           let currentPage = pagination.page,
           let totalPages = pagination.totalPages {
            hasMore = currentPage < totalPages
        } else {
            hasMore = false
        }

        return (records: records, hasMore: hasMore)
    }

    func fetchRateLimits(apiKey: String) async throws -> [ProviderRateLimitInfo] {
        let response = try await client.fetchRateLimits(apiKey: apiKey)
        guard let models = response.data?.rateLimits else { return [] }

        return models.compactMap { modelLimit in
            guard let modelId = modelLimit.apiModelId else { return nil }

            var rpm: Int?
            var tpm: Int?
            var rpd: Int?

            for entry in modelLimit.rateLimits ?? [] {
                switch entry.type {
                case "RPM": rpm = entry.amount
                case "TPM": tpm = entry.amount
                case "RPD": rpd = entry.amount
                default: break
                }
            }

            return ProviderRateLimitInfo(
                model: modelId,
                requestsPerMinute: rpm,
                tokensPerMinute: tpm,
                requestsPerDay: rpd,
                tokensPerDay: nil
            )
        }
    }

    func validateAPIKey(_ apiKey: String) async throws -> Bool {
        try await client.validateKey(apiKey)
    }

    // MARK: - Private Helpers

    /// Extracts the model name from a Venice billing SKU.
    /// Examples:
    ///   "qwen3-vl-235b-a22b-llm-output-mtoken" -> "qwen3-vl-235b-a22b"
    ///   "claude-sonnet-45-llm-cache-write-mtoken" -> "claude-sonnet-45"
    ///   "gemini-3-flash-preview-llm-input-mtoken" -> "gemini-3-flash-preview"
    static func extractModelName(from sku: String) -> String {
        // Venice SKUs follow the pattern: {model-name}-llm-{type}-mtoken
        // Split on "-llm-" and take the first part
        if let range = sku.range(of: "-llm-") {
            return String(sku[sku.startIndex..<range.lowerBound])
        }
        // Fallback: try removing common suffixes
        let suffixes = ["-input-mtoken", "-output-mtoken", "-cache-write-mtoken", "-cache-read-mtoken"]
        for suffix in suffixes {
            if sku.hasSuffix(suffix) {
                return String(sku.dropLast(suffix.count))
            }
        }
        return sku
    }
}
