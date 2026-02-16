import SwiftUI

enum ChartPalette {
    static let colors: [Color] = [
        .indigo,
        Color(red: 0.56, green: 0.27, blue: 0.88), // violet
        Color(red: 0.92, green: 0.28, blue: 0.58), // pink
        Color(red: 0.96, green: 0.62, blue: 0.14), // amber
        Color(red: 0.16, green: 0.78, blue: 0.56), // emerald
        Color(red: 0.08, green: 0.71, blue: 0.80), // cyan
    ]

    static func color(at index: Int) -> Color {
        colors[index % colors.count]
    }

    static let spendGradient = LinearGradient(
        colors: [.indigo.opacity(0.6), .indigo.opacity(0.1)],
        startPoint: .top,
        endPoint: .bottom
    )

    static let inputTokenColor = Color(red: 0.25, green: 0.47, blue: 0.85) // blue
    static let outputTokenColor = Color(red: 0.96, green: 0.62, blue: 0.14) // amber/orange
}

enum ChartFormatters {
    static func formatCurrency(_ value: Double) -> String {
        if value >= 1000 {
            return String(format: "$%.0f", value)
        } else if value >= 1 {
            return String(format: "$%.2f", value)
        } else {
            return String(format: "$%.4f", value)
        }
    }

    static func formatTokens(_ count: Int) -> String {
        if count >= 1_000_000 {
            return String(format: "%.1fM", Double(count) / 1_000_000)
        } else if count >= 1_000 {
            return String(format: "%.1fK", Double(count) / 1_000)
        } else {
            return "\(count)"
        }
    }

    static func formatCompactNumber(_ value: Int) -> String {
        if value >= 1_000_000 {
            return String(format: "%.1fM", Double(value) / 1_000_000)
        } else if value >= 1_000 {
            return String(format: "%.1fK", Double(value) / 1_000)
        }
        return "\(value)"
    }
}
