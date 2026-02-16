import SwiftUI
import Charts

struct SpendChartView: View {
    let data: [DailySummary]
    @State private var hoveredDate: String?

    var body: some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Daily Spend")
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    Spacer()

                    if let hoveredDate, let point = data.first(where: { $0.dateString == hoveredDate }) {
                        Text(ChartFormatters.formatCurrency(point.totalSpendUSD))
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundStyle(.indigo)
                    } else if let total = totalSpend {
                        Text("Total: \(ChartFormatters.formatCurrency(total))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if data.isEmpty {
                    emptyState
                } else {
                    chart
                }
            }
        }
    }

    private var totalSpend: Double? {
        guard !data.isEmpty else { return nil }
        return data.reduce(0) { $0 + $1.totalSpendUSD }
    }

    private var emptyState: some View {
        Text("No spend data available")
            .font(.caption)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, minHeight: 120)
    }

    private var chart: some View {
        Chart(data) { point in
            AreaMark(
                x: .value("Date", point.date, unit: .day),
                y: .value("Spend", point.totalSpendUSD)
            )
            .foregroundStyle(ChartPalette.spendGradient)
            .interpolationMethod(.catmullRom)

            LineMark(
                x: .value("Date", point.date, unit: .day),
                y: .value("Spend", point.totalSpendUSD)
            )
            .foregroundStyle(.indigo)
            .interpolationMethod(.catmullRom)
            .lineStyle(StrokeStyle(lineWidth: 2))

            if hoveredDate == point.dateString {
                PointMark(
                    x: .value("Date", point.date, unit: .day),
                    y: .value("Spend", point.totalSpendUSD)
                )
                .foregroundStyle(.indigo)
                .symbolSize(40)
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: axisStride)) { value in
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .font(.caption2)
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4]))
                    .foregroundStyle(.quaternary)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisValueLabel {
                    if let v = value.as(Double.self) {
                        Text(ChartFormatters.formatCurrency(v))
                            .font(.caption2)
                    }
                }
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [4]))
                    .foregroundStyle(.quaternary)
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Rectangle()
                    .fill(.clear)
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            if let date: Date = proxy.value(atX: location.x) {
                                let formatter = DateFormatter()
                                formatter.dateFormat = "yyyy-MM-dd"
                                hoveredDate = formatter.string(from: date)
                            }
                        case .ended:
                            hoveredDate = nil
                        }
                    }
            }
        }
        .frame(height: 120)
    }

    private var axisStride: Int {
        switch data.count {
        case 0...7: return 1
        case 8...14: return 2
        case 15...30: return 5
        default: return 10
        }
    }
}
