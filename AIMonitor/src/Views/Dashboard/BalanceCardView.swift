import SwiftUI

struct BalanceCardView: View {
    let balance: CurrentBalance

    var body: some View {
        HStack(spacing: 12) {
            // API Credits
            CardView {
                VStack(alignment: .leading, spacing: 4) {
                    Text("API CREDITS")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    balanceLine(
                        value: balance.balanceUSD.map { ChartFormatters.formatCurrency($0) },
                        unit: "USD"
                    )
                    balanceLine(
                        value: balance.balanceDiem.map { String(format: "%.1f", $0) },
                        unit: "DIEM"
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Spent Today
            CardView {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SPENT TODAY")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    balanceLine(
                        value: balance.dailySpendUSD.map { ChartFormatters.formatCurrency($0) },
                        unit: "USD"
                    )
                    balanceLine(
                        value: balance.dailySpendDiem.map { String(format: "%.1f", $0) },
                        unit: "DIEM"
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func balanceLine(value: String?, unit: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(value ?? "--")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(value != nil ? .primary : .secondary)
            Text(unit)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
