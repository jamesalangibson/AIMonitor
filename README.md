# AI Monitor

A macOS menu bar app for monitoring AI provider costs and usage. View daily spend charts, per-model breakdowns, and token usage at a glance without leaving your workflow.

Built on a provider-agnostic architecture — Venice AI is the first supported provider, with the ability to add more (Anthropic, OpenAI, etc.) by implementing a simple protocol.

## Features

- **Menu bar app** - lives in the macOS menu bar, no Dock icon
- **Balance overview** - current USD/DIEM balance and today's spend at a glance
- **Daily spend chart** - line/area chart with hover detail, configurable time ranges (24h/7d/30d/90d)
- **Model breakdown** - horizontal bar chart showing spend per model (top 6)
- **Token usage** - stacked bar chart with input vs output token split
- **Multi-account support** - manage multiple API keys with account filtering
- **Background polling** - auto-refreshes data every 5 minutes
- **Secure storage** - API keys stored in macOS Keychain, never on disk
- **Provider-agnostic** - built on a protocol abstraction, easily extensible to new providers

## Requirements

- macOS 14+ (Sonoma)
- Xcode 15+
- An API key from a supported provider (e.g. [Venice AI](https://venice.ai))

## Building

Open the Xcode project and build:

```bash
cd AIMonitor
open AIMonitor.xcodeproj
```

Or build from the command line:

```bash
cd AIMonitor
xcodebuild -project AIMonitor.xcodeproj -scheme AIMonitor -configuration Debug build
```

## Configuration

All configurable values (API endpoints, polling intervals, UI dimensions) are centralized in `src/App/AppConfig.swift`. No credentials are stored in the codebase — API keys are entered at runtime through the Settings UI and stored securely in the macOS Keychain.

## Project Structure

```
AIMonitor/
├── AIMonitor.xcodeproj
├── Package.swift
└── src/
    ├── App/
    │   ├── AIMonitorApp.swift            # @main, MenuBarExtra scene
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
    │   ├── MenuBarContentView.swift      # Root popover view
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
