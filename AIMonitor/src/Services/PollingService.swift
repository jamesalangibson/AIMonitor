import Foundation

actor PollingService {
    private let dataService: DataAggregationService
    private let keychainService: KeychainService
    private var pollingTask: Task<Void, Never>?
    private var isPolling = false

    var pollingIntervalSeconds: TimeInterval = AppConfig.defaultPollingIntervalSeconds

    init(dataService: DataAggregationService, keychainService: KeychainService) {
        self.dataService = dataService
        self.keychainService = keychainService
    }

    func startPolling() {
        guard pollingTask == nil else { return }
        pollingTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.pollAllAccounts()
                try? await Task.sleep(for: .seconds(await self.pollingIntervalSeconds))
            }
        }
    }

    func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    func pollAllAccounts() async {
        guard !isPolling else {
            NSLog("[AIMonitor] pollAllAccounts skipped - already polling")
            return
        }
        isPolling = true
        defer { isPolling = false }

        do {
            let accounts = try dataService.allActiveAccounts()
            NSLog("[AIMonitor] pollAllAccounts: found %d active accounts", accounts.count)
            for account in accounts {
                guard !Task.isCancelled else { break }
                await pollAccount(account)
            }
        } catch {
            NSLog("[AIMonitor] Failed to fetch accounts for polling: %@", error.localizedDescription)
        }
    }

    func pollAccount(_ account: ProviderAccount) async {
        guard let accountId = account.id else {
            NSLog("[AIMonitor] pollAccount: account has no ID")
            return
        }
        guard let provider = ProviderRegistry.shared.provider(for: account.providerType) else {
            NSLog("[AIMonitor] pollAccount: no provider for type %@", account.providerType)
            return
        }

        NSLog("[AIMonitor] pollAccount: polling account %lld (%@)", accountId, account.displayName)

        let apiKey: String
        do {
            guard let key = try keychainService.retrieve(for: account.keychainReference) else {
                NSLog("[AIMonitor] pollAccount: no API key found in keychain for ref %@", account.keychainReference)
                return
            }
            apiKey = key
            NSLog("[AIMonitor] pollAccount: retrieved API key (length: %d)", apiKey.count)
        } catch {
            NSLog("[AIMonitor] Failed to retrieve API key for %@: %@", account.displayName, error.localizedDescription)
            return
        }

        // Fetch balance
        await fetchAndStoreBalance(provider: provider, apiKey: apiKey, accountId: accountId)

        // Fetch usage records
        await fetchAndStoreUsage(provider: provider, apiKey: apiKey, accountId: accountId)

        // Fetch rate limits
        await fetchAndStoreRateLimits(provider: provider, apiKey: apiKey, accountId: accountId)

        NSLog("[AIMonitor] pollAccount: finished polling account %lld", accountId)
    }

    private func fetchAndStoreBalance(provider: any AIProvider, apiKey: String, accountId: Int64) async {
        do {
            let balanceInfo = try await provider.fetchBalance(apiKey: apiKey)
            NSLog("[AIMonitor] fetchBalance: USD=%@, DIEM=%@, diemSpent=%@",
                  balanceInfo.balanceUSD.map { String($0) } ?? "nil",
                  balanceInfo.balanceDiem.map { String($0) } ?? "nil",
                  balanceInfo.dailySpendDiem.map { String($0) } ?? "nil")
            var snapshot = BalanceSnapshot(
                accountId: accountId,
                timestamp: Date(),
                balanceUSD: balanceInfo.balanceUSD,
                balanceDiem: balanceInfo.balanceDiem,
                dailySpendDiem: balanceInfo.dailySpendDiem
            )
            try dataService.storeBalanceSnapshot(&snapshot)
            NSLog("[AIMonitor] fetchBalance: stored snapshot successfully")
        } catch {
            NSLog("[AIMonitor] Failed to fetch balance for account %lld: %@", accountId, error.localizedDescription)
        }
    }

    private func fetchAndStoreUsage(provider: any AIProvider, apiKey: String, accountId: Int64) async {
        do {
            let latestTimestamp = try dataService.latestUsageTimestamp(accountId: accountId)
            NSLog("[AIMonitor] fetchUsage: latestTimestamp=%@", latestTimestamp.map { "\($0)" } ?? "nil (first fetch)")
            var page = 1
            let limit = 100
            var hasMore = true
            var totalRecords = 0

            while hasMore && !Task.isCancelled {
                let result = try await provider.fetchUsageRecords(
                    apiKey: apiKey,
                    since: latestTimestamp,
                    page: page,
                    limit: limit
                )

                NSLog("[AIMonitor] fetchUsage: page %d returned %d records, hasMore=%d",
                      page, result.records.count, result.hasMore ? 1 : 0)

                if !result.records.isEmpty {
                    if let first = result.records.first {
                        NSLog("[AIMonitor] fetchUsage: first record - model=%@, amount=%f, inputTokens=%d, outputTokens=%d, requestId=%@",
                              first.model, first.amountUSD, first.inputTokens, first.outputTokens, first.externalRequestId)
                    }
                }

                let dbRecords = result.records.map { record in
                    UsageRecord(
                        accountId: accountId,
                        externalRequestId: record.externalRequestId,
                        timestamp: record.timestamp,
                        model: record.model,
                        sku: record.sku,
                        inputTokens: record.inputTokens,
                        outputTokens: record.outputTokens,
                        amountUSD: record.amountUSD,
                        pricePerUnit: record.pricePerUnit,
                        unit: record.unit
                    )
                }

                try dataService.storeUsageRecords(dbRecords)
                totalRecords += dbRecords.count

                hasMore = result.hasMore
                page += 1
            }

            NSLog("[AIMonitor] fetchUsage: stored %d total records", totalRecords)
        } catch {
            NSLog("[AIMonitor] Failed to fetch usage for account %lld: %@", accountId, "\(error)")
        }
    }

    private func fetchAndStoreRateLimits(provider: any AIProvider, apiKey: String, accountId: Int64) async {
        do {
            let rateLimits = try await provider.fetchRateLimits(apiKey: apiKey)
            NSLog("[AIMonitor] fetchRateLimits: got %d model rate limits", rateLimits.count)
            let now = Date()
            let snapshots = rateLimits.map { info in
                RateLimitSnapshot(
                    accountId: accountId,
                    timestamp: now,
                    model: info.model,
                    requestsPerMinute: info.requestsPerMinute,
                    tokensPerMinute: info.tokensPerMinute,
                    requestsPerDay: info.requestsPerDay,
                    tokensPerDay: info.tokensPerDay
                )
            }
            try dataService.storeRateLimits(snapshots)
        } catch {
            NSLog("[AIMonitor] Failed to fetch rate limits for account %lld: %@", accountId, "\(error)")
        }
    }
}
