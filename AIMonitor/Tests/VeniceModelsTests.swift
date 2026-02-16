import XCTest
@testable import AIMonitor

final class VeniceModelsTests: XCTestCase {

    private let decoder = JSONDecoder()

    // MARK: - Balance Response

    func testDecodeBalanceResponse() throws {
        let json = """
        {
            "canConsume": true,
            "consumptionCurrency": "diem",
            "balances": {
                "diem": 15.96,
                "usd": 10.0
            },
            "diemEpochAllocation": 20.0
        }
        """.data(using: .utf8)!

        let response = try decoder.decode(VeniceBalanceResponse.self, from: json)
        XCTAssertEqual(response.canConsume, true)
        XCTAssertEqual(response.consumptionCurrency, "diem")
        XCTAssertEqual(response.balances?.usd, 10.0)
        XCTAssertEqual(response.balances?.diem, 15.96)
        XCTAssertEqual(response.diemEpochAllocation, 20.0)
    }

    func testDecodeBalanceResponse_nullBalances() throws {
        let json = """
        {
            "canConsume": false
        }
        """.data(using: .utf8)!

        let response = try decoder.decode(VeniceBalanceResponse.self, from: json)
        XCTAssertEqual(response.canConsume, false)
        XCTAssertNil(response.balances)
        XCTAssertNil(response.diemEpochAllocation)
    }

    // MARK: - Usage Response

    func testDecodeUsageResponse() throws {
        let json = """
        {
            "data": [
                {
                    "amount": -0.01,
                    "currency": "USD",
                    "inferenceDetails": {
                        "completionTokens": 150,
                        "inferenceExecutionTime": 2000,
                        "promptTokens": 500,
                        "requestId": "req-abc-123"
                    },
                    "notes": null,
                    "pricePerUnitUsd": 0.50,
                    "sku": "qwen3-vl-235b-a22b-llm-output-mtoken",
                    "timestamp": "2025-01-15T10:30:00.000Z",
                    "units": 0.02
                }
            ],
            "pagination": {
                "limit": 100,
                "page": 1,
                "total": 50,
                "totalPages": 1
            }
        }
        """.data(using: .utf8)!

        let response = try decoder.decode(VeniceUsageResponse.self, from: json)
        XCTAssertEqual(response.data.count, 1)

        let item = response.data[0]
        XCTAssertEqual(item.amount, -0.01)
        XCTAssertEqual(item.currency, "USD")
        XCTAssertEqual(item.sku, "qwen3-vl-235b-a22b-llm-output-mtoken")
        XCTAssertEqual(item.inferenceDetails?.promptTokens, 500)
        XCTAssertEqual(item.inferenceDetails?.completionTokens, 150)
        XCTAssertEqual(item.inferenceDetails?.requestId, "req-abc-123")
        XCTAssertEqual(item.pricePerUnitUsd, 0.50)

        XCTAssertEqual(response.pagination?.page, 1)
        XCTAssertEqual(response.pagination?.totalPages, 1)
        XCTAssertEqual(response.pagination?.total, 50)
    }

    func testDecodeUsageResponse_emptyData() throws {
        let json = """
        {
            "data": [],
            "pagination": null
        }
        """.data(using: .utf8)!

        let response = try decoder.decode(VeniceUsageResponse.self, from: json)
        XCTAssertTrue(response.data.isEmpty)
        XCTAssertNil(response.pagination)
    }

    func testDecodeUsageResponse_withWarning() throws {
        let json = """
        {
            "data": [],
            "warningMessage": "Beta endpoint - data may be incomplete"
        }
        """.data(using: .utf8)!

        let response = try decoder.decode(VeniceUsageResponse.self, from: json)
        XCTAssertEqual(response.warningMessage, "Beta endpoint - data may be incomplete")
    }

    // MARK: - Rate Limits Response

    func testDecodeRateLimitsResponse() throws {
        let json = """
        {
            "data": {
                "accessPermitted": true,
                "apiTier": {
                    "id": "free",
                    "isCharged": false
                },
                "balances": {
                    "diem": 15.0,
                    "usd": 10.0
                },
                "rateLimits": [
                    {
                        "apiModelId": "qwen3-235b",
                        "rateLimits": [
                            {"amount": 60, "type": "RPM"},
                            {"amount": 100000, "type": "TPM"},
                            {"amount": 1000, "type": "RPD"}
                        ]
                    }
                ]
            }
        }
        """.data(using: .utf8)!

        let response = try decoder.decode(VeniceRateLimitsResponse.self, from: json)
        XCTAssertEqual(response.data?.accessPermitted, true)
        XCTAssertEqual(response.data?.apiTier?.id, "free")
        XCTAssertEqual(response.data?.rateLimits?.count, 1)

        let modelLimit = response.data?.rateLimits?[0]
        XCTAssertEqual(modelLimit?.apiModelId, "qwen3-235b")
        XCTAssertEqual(modelLimit?.rateLimits?.count, 3)
    }

    // MARK: - API Error

    func testDecodeAPIError() throws {
        let json = """
        {
            "error": {
                "message": "Invalid API key",
                "type": "authentication_error",
                "code": "invalid_api_key"
            }
        }
        """.data(using: .utf8)!

        let error = try decoder.decode(VeniceAPIError.self, from: json)
        XCTAssertEqual(error.error?.message, "Invalid API key")
        XCTAssertEqual(error.error?.type, "authentication_error")
        XCTAssertEqual(error.error?.code, "invalid_api_key")
    }

    func testDecodeAPIError_flatMessage() throws {
        let json = """
        {
            "message": "Something went wrong"
        }
        """.data(using: .utf8)!

        let error = try decoder.decode(VeniceAPIError.self, from: json)
        XCTAssertNil(error.error)
        XCTAssertEqual(error.message, "Something went wrong")
    }
}
