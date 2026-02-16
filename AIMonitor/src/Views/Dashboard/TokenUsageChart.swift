import SwiftUI

struct TokenUsageChart: View {
    let data: [ModelSummary]

    var body: some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Tokens by Model")
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    Spacer()

                    HStack(spacing: 12) {
                        legendItem(color: ChartPalette.inputTokenColor, label: "Input")
                        legendItem(color: ChartPalette.outputTokenColor, label: "Output")
                    }
                }

                if data.filter({ $0.totalTokens > 0 }).isEmpty {
                    Text("No token data available")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, minHeight: 60)
                } else {
                    VStack(spacing: 4) {
                        ForEach(data.filter { $0.totalTokens > 0 }) { model in
                            HStack {
                                Text(model.displayName)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                Spacer()
                                Text("\(ChartFormatters.formatTokens(model.totalInputTokens)) in")
                                    .font(.caption2)
                                    .foregroundStyle(ChartPalette.inputTokenColor)
                                Text("/")
                                    .font(.caption2)
                                    .foregroundStyle(.quaternary)
                                Text("\(ChartFormatters.formatTokens(model.totalOutputTokens)) out")
                                    .font(.caption2)
                                    .foregroundStyle(ChartPalette.outputTokenColor)
                            }
                        }
                    }
                }
            }
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}
