import XCTest
@testable import AIMonitor

final class ProviderRegistryTests: XCTestCase {

    func testSharedInstance_exists() {
        let registry = ProviderRegistry.shared
        XCTAssertNotNil(registry)
    }

    func testAvailableTypes_containsVenice() {
        let types = ProviderRegistry.shared.availableTypes
        XCTAssertTrue(types.contains("venice"))
    }

    func testProvider_forVenice_returnsProvider() {
        let provider = ProviderRegistry.shared.provider(for: "venice")
        XCTAssertNotNil(provider)
    }

    func testProvider_forUnknown_returnsNil() {
        let provider = ProviderRegistry.shared.provider(for: "nonexistent")
        XCTAssertNil(provider)
    }

    func testDisplayName_forVenice() {
        let name = ProviderRegistry.shared.displayName(for: "venice")
        XCTAssertEqual(name, "Venice AI")
    }

    func testDisplayName_forUnknown_returnsType() {
        let name = ProviderRegistry.shared.displayName(for: "openai")
        XCTAssertEqual(name, "openai")
    }

    func testVeniceProvider_staticProperties() {
        XCTAssertEqual(VeniceProvider.providerType, "venice")
        XCTAssertEqual(VeniceProvider.displayName, "Venice AI")
    }
}
