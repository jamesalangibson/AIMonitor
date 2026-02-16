import Foundation

final class ProviderRegistry: Sendable {
    static let shared = ProviderRegistry()

    private let providers: [String: any AIProvider]

    private init() {
        let venice = VeniceProvider()
        providers = [
            VeniceProvider.providerType: venice,
        ]
    }

    func provider(for type: String) -> (any AIProvider)? {
        providers[type]
    }

    var availableTypes: [String] {
        Array(providers.keys).sorted()
    }

    var availableProviders: [(type: String, displayName: String)] {
        providers.map { (type: $0.key, displayName: "\(type(of: $0.value))") }
            .sorted { $0.type < $1.type }
    }

    func displayName(for type: String) -> String {
        switch type {
        case VeniceProvider.providerType: return VeniceProvider.displayName
        default: return type
        }
    }
}
