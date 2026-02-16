import XCTest
@testable import AIMonitor

final class AppConfigTests: XCTestCase {

    func testVeniceBaseURL() {
        XCTAssertEqual(AppConfig.Venice.baseURL, "https://api.venice.ai/api/v1")
    }

    func testPollingInterval_is5Minutes() {
        XCTAssertEqual(AppConfig.defaultPollingIntervalSeconds, 300)
    }

    func testStalenessThreshold_is1Hour() {
        XCTAssertEqual(AppConfig.refreshStalenessThresholdSeconds, 3600)
    }

    func testUsageFetchPageSize() {
        XCTAssertEqual(AppConfig.usageFetchPageSize, 100)
    }

    func testKeychainServiceName() {
        XCTAssertEqual(AppConfig.keychainServiceName, "com.aimonitor.apikeys")
    }

    func testDatabaseDirectoryName() {
        XCTAssertEqual(AppConfig.databaseDirectoryName, "AIMonitor")
    }

    func testDatabaseFileName() {
        XCTAssertEqual(AppConfig.databaseFileName, "tracker.sqlite")
    }

    func testTopModelsCount() {
        XCTAssertEqual(AppConfig.topModelsCount, 6)
    }

    func testPopoverDimensions() {
        XCTAssertEqual(AppConfig.popoverWidth, 580)
        XCTAssertEqual(AppConfig.popoverMinHeight, 400)
        XCTAssertEqual(AppConfig.popoverIdealHeight, 560)
        XCTAssertEqual(AppConfig.sidebarWidth, 170)
        XCTAssertGreaterThan(AppConfig.popoverWidth, AppConfig.sidebarWidth)
        XCTAssertLessThanOrEqual(AppConfig.popoverMinHeight, AppConfig.popoverIdealHeight)
    }
}
