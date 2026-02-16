import Foundation

struct ModelSummary: Identifiable, Sendable {
    var id: String { model }
    let model: String
    let totalSpendUSD: Double
    let totalRequests: Int
    let totalInputTokens: Int
    let totalOutputTokens: Int

    var totalTokens: Int { totalInputTokens + totalOutputTokens }
    var displayName: String {
        model.components(separatedBy: "/").last ?? model
    }
}
