# AI Monitor

A macOS menu bar app for monitoring AI provider costs and usage. View daily spend charts, per-model breakdowns, and token usage at a glance without leaving your workflow.

Built on a provider-agnostic architecture — Venice AI is the first supported provider, with the ability to add more (Anthropic, OpenAI, etc.) by implementing a simple protocol.

## Features

- **Menu bar app** - lives in the macOS menu bar, no Dock icon
- **Balance overview** - current USD/DIEM balance and today's spend at a glance
- **Daily spend chart** - line/area chart with hover detail, configurable time ranges (24h/7d/30d/90d)
- **Model breakdown** - horizontal bar chart showing spend per model (top 6)
- **Token usage** - stacked bar chart with input vs output token split
- **Multi-account support** - manage multiple API keys with account filtering, grouped by provider
- **Background polling** - auto-refreshes data every 5 minutes
- **Secure storage** - API keys stored in macOS Keychain, never on disk
- **Provider-agnostic** - built on a protocol abstraction, easily extensible to new providers

## Requirements

- macOS 14+ (Sonoma)
- Xcode 15+ (only needed if building from source)
- An API key from a supported provider (e.g. [Venice AI](https://venice.ai))

## Getting Started

### Option 1: Pre-built app

If someone has already built the app, you can copy `AIMonitor.app` to your `/Applications` folder and run it directly. On first launch, macOS may block it — right-click the app and select **Open** to bypass Gatekeeper.

### Option 2: Build from source

1. Clone the repo:
   ```bash
   git clone git@github.com:jamesalangibson/AIMonitor.git
   cd AIMonitor/AIMonitor
   ```

2. Build with Xcode CLI:
   ```bash
   xcodebuild -project AIMonitor.xcodeproj -scheme AIMonitor -configuration Debug build
   ```

3. Copy to Applications:
   ```bash
   cp -R ~/Library/Developer/Xcode/DerivedData/AIMonitor-*/Build/Products/Debug/AIMonitor.app /Applications/
   ```

4. Launch:
   ```bash
   open /Applications/AIMonitor.app
   ```

Or open `AIMonitor.xcodeproj` in Xcode and press **Cmd+R**.

### First run

1. Click the **AI** icon in your menu bar
2. Click **Add API Key** (or go to Settings)
3. Enter your provider API key
4. Data will start populating after the first poll (up to 5 minutes, or click the refresh button)

## Usage

- **Left-click** the menu bar icon to open the dashboard
- **Right-click** the menu bar icon to quit
- Use the time range picker (24h / 7d / 30d / 90d) to adjust chart data
- Switch between accounts in the sidebar, grouped by provider
- Resize the window by dragging its edges

## Configuration

All configurable values (API endpoints, polling intervals, UI dimensions) are centralized in `src/App/AppConfig.swift`. No credentials are stored in the codebase — API keys are entered at runtime through the Settings UI and stored securely in the macOS Keychain.

## Project Structure

```
AIMonitor/
├── AIMonitor.xcodeproj
├── Package.swift
└── src/
    ├── App/
    │   ├── AIMonitorApp.swift            # @main, NSPanel-based menu bar app
    │   ├── AppState.swift                # @Observable central state
    │   └── AppConfig.swift               # Centralized configuration
    ├── Models/
    │   ├── Domain/                       # View-facing structs
    │   │   ├── DailySummary.swift
    │   │   ├── ModelSummary.swift
    │   │   └── CurrentBalance.swift
    │   └── Database/                     # GRDB records + migrations
    │       ├── DatabaseManager.swift
    │       ├── Records.swift
    │       └── Migrations.swift
    ├── Providers/
    │   ├── AIProvider.swift              # Protocol for all providers
    │   ├── ProviderRegistry.swift
    │   └── Venice/
    │       ├── VeniceProvider.swift       # AIProvider conformance
    │       ├── VeniceAPIClient.swift      # HTTP client
    │       └── VeniceModels.swift        # Codable API response types
    ├── Services/
    │   ├── PollingService.swift          # Background timer-based fetching
    │   ├── KeychainService.swift         # macOS Keychain CRUD
    │   └── DataAggregationService.swift
    ├── Views/
    │   ├── MenuBarContentView.swift      # Root view with sidebar
    │   ├── Dashboard/
    │   │   ├── BalanceCardView.swift
    │   │   ├── SpendChartView.swift
    │   │   ├── ModelBreakdownChart.swift
    │   │   └── TokenUsageChart.swift
    │   ├── Settings/
    │   │   ├── SettingsView.swift
    │   │   └── APIKeySettingsView.swift
    │   └── Shared/
    │       ├── CardView.swift
    │       └── ChartStyles.swift
    └── Resources/
        ├── Assets.xcassets
        └── Info.plist
```

## Architecture

- **Provider protocol** (`AIProvider`) — adding a new AI provider (e.g. Anthropic, OpenAI) requires implementing this protocol and registering in `ProviderRegistry`. No view or database changes needed.
- **SQLite via GRDB.swift** — local storage with 5 tables for usage records, balance snapshots, rate limits, model pricing, and provider accounts. Usage records are deduped on `(accountId, externalRequestId)`.
- **macOS Keychain** — API keys are stored securely using `Security.framework`, never written to disk or logged.
- **SwiftUI Charts** — native charting with Swift Charts framework.

## Supported Providers

### Venice AI

| Endpoint | Purpose |
|----------|---------|
| `GET /api/v1/billing/usage` | Per-request usage history with token counts and cost |
| `GET /api/v1/billing/balance` | Current USD/DIEM balance |
| `GET /api/v1/api_keys/rate_limits` | Rate limits per model and balance info |

## Dependencies

| Package | Purpose |
|---------|---------|
| [GRDB.swift](https://github.com/groue/GRDB.swift) | SQLite ORM with migrations |
| Swift Charts (Apple) | Native charting framework |
| Security.framework (Apple) | Keychain access |
