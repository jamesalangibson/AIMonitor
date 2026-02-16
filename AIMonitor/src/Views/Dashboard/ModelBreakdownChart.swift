import SwiftUI
import Charts

struct ModelBreakdownChart: View {
    let data: [ModelSummary]

    var body: some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Spend by Model")
                    .font(.subheadline)
                    .fontWeight(.semibold)

                if data.isEmpty {
                    Text("No model data available")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, minHeight: 100)
                } else {
                    chart
                }
            }
        }
    }

    private var chart: some View {
        Chart(Array(data.enumerated()), id: \.element.id) { index, model in
            BarMark(
                x: .value("Spend", model.totalSpendUSD),
                y: .value("Model", model.displayName)
            )
            .foregroundStyle(ChartPalette.color(at: index))
            .cornerRadius(4)
            .annotation(position: .trailing, spacing: 4) {
                Text(ChartFormatters.formatCurrency(model.totalSpendUSD))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .chartXAxis {
            AxisMarks(position: .bottom) { value in
                AxisValueLabel {
                    if let v = value.as(Double.self) {
                        Text(ChartFormatters.formatCurrency(v))
                            .font(.caption2)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisValueLabel()
                    .font(.caption2)
            }
        }
        .frame(height: CGFloat(max(data.count, 1)) * 28 + 20)
    }
}
