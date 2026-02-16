import Foundation

struct CurrentBalance: Sendable {
    let balanceUSD: Double?
    let balanceDiem: Double?
    let dailySpendUSD: Double?
    let dailySpendDiem: Double?
    let todayRequests: Int
    let todayTokens: Int
    let lastUpdated: Date?

    static let empty = CurrentBalance(
        balanceUSD: nil,
        balanceDiem: nil,
        dailySpendUSD: nil,
        dailySpendDiem: nil,
        todayRequests: 0,
        todayTokens: 0,
        lastUpdated: nil
    )
}
