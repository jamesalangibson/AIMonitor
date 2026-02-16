import SwiftUI

struct MenuBarContentView: View {
    @Environment(AppState.self) private var appState
    @State private var sidebarExpanded = true

    private var accountsByProvider: [ProviderGroup] {
        let grouped = Dictionary(grouping: appState.accounts) { $0.providerType }
        return grouped.keys.sorted().map { type in
            ProviderGroup(
                providerType: type,
                displayName: ProviderRegistry.shared.displayName(for: type),
                accounts: grouped[type] ?? []
            )
        }
    }

    private var contentWidth: CGFloat {
        appState.hasAccounts && !appState.showingSettings
            ? (sidebarExpanded ? AppConfig.popoverWidth : AppConfig.popoverWidth - AppConfig.sidebarWidth)
            : AppConfig.popoverWidth
    }

    var body: some View {
        Group {
            if appState.showingSettings {
                SettingsView()
            } else if !appState.hasAccounts {
                onboardingView
            } else {
                mainLayout
            }
        }
        .frame(
            minWidth: contentWidth,
            maxWidth: contentWidth,
            minHeight: AppConfig.popoverMinHeight,
            idealHeight: AppConfig.popoverIdealHeight,
            maxHeight: .infinity
        )
        .animation(.easeInOut(duration: 0.2), value: sidebarExpanded)
        .onAppear {
            appState.applyAppearance()
            appState.loadData()
            appState.refreshIfStale()
            appState.startPolling()
        }
    }

    // MARK: - Main Layout

    private var mainLayout: some View {
        HStack(spacing: 0) {
            if sidebarExpanded {
                sidebar
                Divider()
            }
            dashboardContent
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            // App title
            HStack {
                Text("AI Monitor")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 10)

            // Account list
            ScrollView {
                VStack(spacing: 2) {
                    sidebarRow(
                        label: "All Accounts",
                        icon: "square.stack.3d.up",
                        isSelected: appState.selectedAccountId == nil
                    ) {
                        appState.selectedAccountId = nil
                        appState.loadData()
                    }

                    ForEach(accountsByProvider, id: \.providerType) { group in
                        // Provider section header
                        Text(group.displayName)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.tertiary)
                            .textCase(.uppercase)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 8)
                            .padding(.top, 10)
                            .padding(.bottom, 2)

                        ForEach(group.accounts) { account in
                            sidebarRow(
                                label: account.displayName,
                                icon: "server.rack",
                                isSelected: appState.selectedAccountId == account.id
                            ) {
                                appState.selectedAccountId = account.id
                                appState.loadData()
                            }
                        }
                    }
                }
                .padding(.horizontal, 8)
            }

            Spacer()

            Divider()
                .padding(.horizontal, 12)

            // Settings button
            Button {
                appState.showingSettings = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "gear")
                        .font(.system(size: 12))
                    Text("Settings")
                        .font(.system(size: 12))
                    Spacer()
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Quit button
            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "xmark.circle")
                        .font(.system(size: 12))
                    Text("Quit")
                        .font(.system(size: 12))
                    Spacer()
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .frame(width: AppConfig.sidebarWidth)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.3))
    }

    private func sidebarRow(label: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                    .foregroundStyle(isSelected ? .white : .secondary)
                    .frame(width: 16)
                    .padding(.top, 1)

                Text(label)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? .white : .primary)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected ? Color.accentColor.opacity(0.5) : .clear)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Dashboard

    private var dashboardContent: some View {
        VStack(spacing: 0) {
            dashboardHeader
            Divider()

            ScrollView {
                VStack(spacing: 12) {
                    BalanceCardView(balance: appState.currentBalance)
                    SpendChartView(data: appState.dailySummaries)
                    ModelBreakdownChart(data: appState.modelSummaries)
                    TokenUsageChart(data: appState.modelSummaries)
                }
                .padding(12)
            }
        }
    }

    private var dashboardHeader: some View {
        @Bindable var state = appState

        return HStack(spacing: 8) {
            // Sidebar toggle
            Button {
                sidebarExpanded.toggle()
            } label: {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 12))
            }
            .buttonStyle(.plain)
            .foregroundStyle(sidebarExpanded ? .primary : .secondary)

            // Time range picker
            Picker("Range", selection: $state.selectedTimeRange) {
                ForEach(TimeRange.allCases) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 160)
            .onChange(of: appState.selectedTimeRange) {
                appState.loadData()
            }

            Spacer()

            // Refresh button
            Button {
                Task { await appState.refresh() }
            } label: {
                if appState.isLoading {
                    ProgressView()
                        .scaleEffect(0.5)
                        .frame(width: 14, height: 14)
                } else {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12))
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .disabled(appState.isLoading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - Onboarding

    private var onboardingView: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("Welcome to AI Monitor")
                .font(.title3)
                .fontWeight(.semibold)

            Text("Add an AI provider API key to start tracking usage and spending.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button("Add API Key") {
                appState.showingSettings = true
            }
            .buttonStyle(.borderedProminent)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct ProviderGroup {
    let providerType: String
    let displayName: String
    let accounts: [ProviderAccount]
}