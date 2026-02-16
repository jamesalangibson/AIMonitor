import SwiftUI

struct APIKeySettingsView: View {
    @Environment(AppState.self) private var appState
    @State private var apiKey = ""
    @State private var displayName = ""
    @State private var selectedProvider = VeniceProvider.providerType
    @State private var isValidating = false
    @State private var validationError: String?
    @State private var showSuccess = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add API Key")
                .font(.headline)

            VStack(alignment: .leading, spacing: 8) {
                Text("Provider")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Picker("Provider", selection: $selectedProvider) {
                    ForEach(ProviderRegistry.shared.availableTypes, id: \.self) { type in
                        Text(ProviderRegistry.shared.displayName(for: type))
                            .tag(type)
                    }
                }
                .labelsHidden()
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Display Name")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                TextField("My Venice Account", text: $displayName)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("API Key")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                SecureField("Paste your API key", text: $apiKey)
                    .textFieldStyle(.roundedBorder)
            }

            if let error = validationError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            if showSuccess {
                Text("Account added successfully!")
                    .font(.caption)
                    .foregroundStyle(.green)
            }

            HStack {
                Spacer()
                Button(action: addAccount) {
                    if isValidating {
                        ProgressView()
                            .scaleEffect(0.7)
                            .frame(width: 16, height: 16)
                    } else {
                        Text("Add Account")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(apiKey.isEmpty || isValidating)
            }

            if !appState.accounts.isEmpty {
                Divider()

                Text("Active Accounts")
                    .font(.headline)

                ForEach(appState.accounts) { account in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(account.displayName)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text(ProviderRegistry.shared.displayName(for: account.providerType))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Button(role: .destructive) {
                            appState.removeAccount(account)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                        }
                        .buttonStyle(.borderless)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func addAccount() {
        let name = displayName.isEmpty ? ProviderRegistry.shared.displayName(for: selectedProvider) : displayName
        isValidating = true
        validationError = nil
        showSuccess = false

        Task {
            do {
                try await appState.addAccount(
                    providerType: selectedProvider,
                    displayName: name,
                    apiKey: apiKey
                )
                apiKey = ""
                displayName = ""
                showSuccess = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    showSuccess = false
                }
            } catch {
                validationError = error.localizedDescription
            }
            isValidating = false
        }
    }
}
