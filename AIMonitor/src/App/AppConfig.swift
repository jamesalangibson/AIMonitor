import Foundation

enum AppConfig {
    // MARK: - Provider API Endpoints

    enum Venice {
        static let baseURL = "https://api.venice.ai/api/v1"
    }

    // MARK: - Polling

    static let defaultPollingIntervalSeconds: TimeInterval = 300 // 5 minutes
    static let refreshStalenessThresholdSeconds: TimeInterval = 3600 // 1 hour
    static let usageFetchPageSize = 100

    // MARK: - Keychain

    static let keychainServiceName = "com.aimonitor.apikeys"

    // MARK: - Database

    static let databaseDirectoryName = "AIMonitor"
    static let databaseFileName = "tracker.sqlite"

    // MARK: - App Info

    static let appVersion = "2026.02.15.1"

    // MARK: - UI

    static let popoverWidth: CGFloat = 580
    static let popoverMinHeight: CGFloat = 400
    static let popoverIdealHeight: CGFloat = 560
    static let sidebarWidth: CGFloat = 170
    static let topModelsCount = 6
}
