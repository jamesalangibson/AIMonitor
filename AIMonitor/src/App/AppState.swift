import Foundation
import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

enum TimeRange: String, CaseIterable, Identifiable {
    case day = "24h"
    case week = "7d"
    case month = "30d"
    case quarter = "90d"

    var id: String { rawValue }

    var startDate: Date {
        let calendar = Calendar.current
        switch self {
        case .day: return calendar.date(byAdding: .day, value: -1, to: Date())!
        case .week: return calendar.date(byAdding: .day, value: -7, to: Date())!
        case .month: return calendar.date(byAdding: .day, value: -30, to: Date())!
        case .quarter: return calendar.date(byAdding: .day, value: -90, to: Date())!
        }
    }
}

@Observable
@MainActor
final class AppState {
    // MARK: - Dependencies

    let dbManager: DatabaseManager
    let dataService: DataAggregationService
    let keychainService: KeychainService
    let pollingService: PollingService

    // MARK: - View State

    var selectedTimeRange: TimeRange = .week
    var selectedAccountId: Int64? = nil // nil = all accounts
    var showingSettings = false
    var isLoading = false
    var errorMessage: String?

    var appearanceMode: AppearanceMode {
        didSet {
            UserDefaults.standard.set(appearanceMode.rawValue, forKey: "com.aimonitor.appearanceMode")
            applyAppearance()
        }
    }

    // MARK: - Staleness Tracking

    private let lastRefreshKey = "com.aimonitor.lastRefreshDate"

    var lastRefreshDate: Date? {
        get { UserDefaults.standard.object(forKey: lastRefreshKey) as? Date }
        set { UserDefaults.standard.set(newValue, forKey: lastRefreshKey) }
    }

    var isDataStale: Bool {
        guard let last = lastRefreshDate else { return true }
        return Date().timeIntervalSince(last) > AppConfig.refreshStalenessThresholdSeconds
    }

    // MARK: - Data

    var accounts: [ProviderAccount] = []
    var currentBalance: CurrentBalance = .empty
    var dailySummaries: [DailySummary] = []
    var modelSummaries: [ModelSummary] = []

    // MARK: - Computed

    var hasAccounts: Bool { !accounts.isEmpty }
    var hasData: Bool { !dailySummaries.isEmpty || currentBalance.balanceUSD != nil }

    var selectedAccountIds: [Int64]? {
        if let selectedAccountId {
            return [selectedAccountId]
        }
        return nil
    }

    // MARK: - Init

    init() {
        let raw = UserDefaults.standard.string(forKey: "com.aimonitor.appearanceMode") ?? "Dark"
        self.appearanceMode = AppearanceMode(rawValue: raw) ?? .dark

        do {
            self.dbManager = try DatabaseManager()
        } catch {
            fatalError("Failed to initialize database: \(error)")
        }

        self.keychainService = KeychainService()
        self.dataService = DataAggregationService(dbManager: dbManager)
        self.pollingService = PollingService(dataService: dataService, keychainService: keychainService)
    }

    func applyAppearance() {
        NSApp?.appearance = appearanceMode.nsAppearance
    }

    // MARK: - Actions

    func loadData() {
        do {
            accounts = try dataService.allActiveAccounts()
            currentBalance = try dataService.currentBalance(accountIds: selectedAccountIds)
            dailySummaries = try dataService.dailySummaries(
                accountIds: selectedAccountIds,
                since: selectedTimeRange.startDate
            )
            modelSummaries = try dataService.modelSummaries(
                accountIds: selectedAccountIds,
                since: selectedTimeRange.startDate
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refresh() async {
        isLoading = true
        await pollingService.pollAllAccounts()
        lastRefreshDate = Date()
        isLoading = false
        loadData()
    }

    func refreshIfStale() {
        guard isDataStale, hasAccounts, !isLoading else { return }
        Task { await refresh() }
    }

    func startPolling() {
        Task {
            await pollingService.startPolling()
        }
    }

    func addAccount(providerType: String, displayName: String, apiKey: String) async throws {
        let keychainRef = "aimonitor.\(providerType).\(UUID().uuidString)"

        // Validate key
        guard let provider = ProviderRegistry.shared.provider(for: providerType) else {
            throw NSError(domain: "AppState", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unknown provider: \(providerType)"])
        }

        let isValid = try await provider.validateAPIKey(apiKey)
        guard isValid else {
            throw NSError(domain: "AppState", code: 2, userInfo: [NSLocalizedDescriptionKey: "Invalid API key"])
        }

        // Save to keychain
        try keychainService.save(apiKey: apiKey, for: keychainRef)

        // Create account record
        var account = ProviderAccount(
            providerType: providerType,
            displayName: displayName,
            keychainReference: keychainRef,
            isActive: true,
            createdAt: Date(),
            updatedAt: Date()
        )
        try dataService.createAccount(&account)

        // Show account in list immediately
        loadData()

        // Fetch data from API immediately
        isLoading = true
        await pollingService.pollAccount(account)
        lastRefreshDate = Date()
        isLoading = false

        // Reload with fetched data
        loadData()
    }

    func removeAccount(_ account: ProviderAccount) {
        guard let id = account.id else { return }
        do {
            try keychainService.delete(for: account.keychainReference)
            try dataService.deleteAccount(id: id)
            loadData()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
