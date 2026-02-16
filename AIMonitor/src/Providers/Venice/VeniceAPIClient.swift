import Foundation

enum VeniceClientError: Error, LocalizedError {
    case invalidURL
    case httpError(statusCode: Int, message: String?)
    case decodingError(Error)
    case networkError(Error)
    case unauthorized

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL"
        case .httpError(let code, let message):
            return "HTTP \(code): \(message ?? "Unknown error")"
        case .decodingError(let error):
            return "Failed to parse response: \(error.localizedDescription)"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .unauthorized:
            return "Invalid or expired API key"
        }
    }
}

actor VeniceAPIClient {
    private let baseURL = AppConfig.Venice.baseURL
    private let session: URLSession
    private let decoder: JSONDecoder

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
        self.decoder = JSONDecoder()
    }

    // MARK: - Balance

    func fetchBalance(apiKey: String) async throws -> VeniceBalanceResponse {
        let data = try await performRequest(
            path: "/billing/balance",
            apiKey: apiKey
        )

        NSLog("[AIMonitor] Balance raw response: %@", String(data: data, encoding: .utf8) ?? "non-utf8")

        do {
            return try decoder.decode(VeniceBalanceResponse.self, from: data)
        } catch {
            NSLog("[AIMonitor] Balance decode error: %@", "\(error)")
            throw VeniceClientError.decodingError(error)
        }
    }

    // MARK: - Usage

    func fetchUsage(apiKey: String, since: Date?, page: Int, limit: Int) async throws -> VeniceUsageResponse {
        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "page", value: "\(page)"),
            URLQueryItem(name: "limit", value: "\(limit)"),
            URLQueryItem(name: "sortOrder", value: "desc"),
        ]

        if let since {
            let formatter = ISO8601DateFormatter()
            queryItems.append(URLQueryItem(name: "startDate", value: formatter.string(from: since)))
        }

        let data = try await performRequest(
            path: "/billing/usage",
            apiKey: apiKey,
            queryItems: queryItems
        )

        let rawStr = String(data: data, encoding: .utf8) ?? "non-utf8"
        NSLog("[AIMonitor] Usage raw response (first 1000 chars): %@", String(rawStr.prefix(1000)))

        do {
            return try decoder.decode(VeniceUsageResponse.self, from: data)
        } catch {
            NSLog("[AIMonitor] Usage decode error: %@", "\(error)")
            throw VeniceClientError.decodingError(error)
        }
    }

    // MARK: - Rate Limits

    func fetchRateLimits(apiKey: String) async throws -> VeniceRateLimitsResponse {
        let data = try await performRequest(
            path: "/api_keys/rate_limits",
            apiKey: apiKey
        )

        NSLog("[AIMonitor] RateLimits raw response (first 500 chars): %@", String(String(data: data, encoding: .utf8)?.prefix(500) ?? "non-utf8"))

        do {
            return try decoder.decode(VeniceRateLimitsResponse.self, from: data)
        } catch {
            NSLog("[AIMonitor] RateLimits decode error: %@", "\(error)")
            throw VeniceClientError.decodingError(error)
        }
    }

    // MARK: - Validate Key

    func validateKey(_ apiKey: String) async throws -> Bool {
        do {
            _ = try await performRequest(
                path: "/api_keys/rate_limits",
                apiKey: apiKey
            )
            return true
        } catch VeniceClientError.unauthorized {
            return false
        }
    }

    // MARK: - Private

    private func performRequest(
        path: String,
        apiKey: String,
        queryItems: [URLQueryItem] = []
    ) async throws -> Data {
        guard var components = URLComponents(string: baseURL + path) else {
            throw VeniceClientError.invalidURL
        }

        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }

        guard let url = components.url else {
            throw VeniceClientError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw VeniceClientError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw VeniceClientError.networkError(
                NSError(domain: "VeniceAPI", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
            )
        }

        switch httpResponse.statusCode {
        case 200...299:
            return data
        case 401, 403:
            throw VeniceClientError.unauthorized
        default:
            let errorMessage: String?
            if let apiError = try? decoder.decode(VeniceAPIError.self, from: data) {
                errorMessage = apiError.error?.message ?? apiError.message
            } else {
                errorMessage = String(data: data, encoding: .utf8)
            }
            throw VeniceClientError.httpError(statusCode: httpResponse.statusCode, message: errorMessage)
        }
    }
}
