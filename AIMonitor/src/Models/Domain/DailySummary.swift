import Foundation

struct DailySummary: Identifiable, Sendable {
    var id: String { dateString }
    let date: Date
    let dateString: String
    let totalSpendUSD: Double
    let totalRequests: Int
    let totalInputTokens: Int
    let totalOutputTokens: Int

    var totalTokens: Int { totalInputTokens + totalOutputTokens }
}
