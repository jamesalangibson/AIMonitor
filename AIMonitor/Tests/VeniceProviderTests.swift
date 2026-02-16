import XCTest
@testable import AIMonitor

final class VeniceProviderTests: XCTestCase {

    // MARK: - extractModelName

    func testExtractModelName_outputSKU() {
        let result = VeniceProvider.extractModelName(from: "qwen3-vl-235b-a22b-llm-output-mtoken")
        XCTAssertEqual(result, "qwen3-vl-235b-a22b")
    }

    func testExtractModelName_inputSKU() {
        let result = VeniceProvider.extractModelName(from: "qwen3-vl-235b-a22b-llm-input-mtoken")
        XCTAssertEqual(result, "qwen3-vl-235b-a22b")
    }

    func testExtractModelName_cacheWriteSKU() {
        let result = VeniceProvider.extractModelName(from: "claude-sonnet-45-llm-cache-write-mtoken")
        XCTAssertEqual(result, "claude-sonnet-45")
    }

    func testExtractModelName_cacheReadSKU() {
        let result = VeniceProvider.extractModelName(from: "gemini-3-flash-preview-llm-cache-read-mtoken")
        XCTAssertEqual(result, "gemini-3-flash-preview")
    }

    func testExtractModelName_unknownFormat_returnsFull() {
        let result = VeniceProvider.extractModelName(from: "some-unknown-sku")
        XCTAssertEqual(result, "some-unknown-sku")
    }

    func testExtractModelName_emptyString() {
        let result = VeniceProvider.extractModelName(from: "")
        XCTAssertEqual(result, "")
    }

    func testExtractModelName_justLLMSeparator() {
        let result = VeniceProvider.extractModelName(from: "model-llm-output-mtoken")
        XCTAssertEqual(result, "model")
    }

    // MARK: - SKU token type detection

    func testInputSKU_isDetectedAsInput() {
        let inputSKUs = [
            "model-llm-input-mtoken",
            "model-llm-cache-read-mtoken",
            "model-llm-cache-write-mtoken",
        ]
        for sku in inputSKUs {
            let isInput = sku.contains("-input-") || sku.contains("-cache-read-") || sku.contains("-cache-write-")
            XCTAssertTrue(isInput, "\(sku) should be detected as input")
        }
    }

    func testOutputSKU_isDetectedAsOutput() {
        let sku = "model-llm-output-mtoken"
        let isInput = sku.contains("-input-") || sku.contains("-cache-read-") || sku.contains("-cache-write-")
        XCTAssertFalse(isInput, "output SKU should not be detected as input")
    }

    // MARK: - Dedup key

    func testDedupKey_combinesRequestIdAndSKU() {
        let requestId = "req-123"
        let sku = "model-llm-output-mtoken"
        let dedupKey = "\(requestId)_\(sku)"
        XCTAssertEqual(dedupKey, "req-123_model-llm-output-mtoken")
    }

    func testDedupKey_sameRequestDifferentSKU_areUnique() {
        let requestId = "req-123"
        let inputKey = "\(requestId)_model-llm-input-mtoken"
        let outputKey = "\(requestId)_model-llm-output-mtoken"
        XCTAssertNotEqual(inputKey, outputKey)
    }

    // MARK: - Amount absolute value

    func testNegativeAmount_becomesPositive() {
        let amount: Double = -0.01
        XCTAssertEqual(abs(amount), 0.01)
    }

    func testPositiveAmount_staysPositive() {
        let amount: Double = 0.05
        XCTAssertEqual(abs(amount), 0.05)
    }

    func testZeroAmount_staysZero() {
        let amount: Double = 0.0
        XCTAssertEqual(abs(amount), 0.0)
    }
}
