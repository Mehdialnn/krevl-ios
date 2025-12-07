import Foundation

/// API client for communicating with Krevl backend
final class APIClient {
    
    // MARK: - Properties
    
    private var apiKey: String?
    private var baseURL: String = "https://api.krevl.com"
    
    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        return URLSession(configuration: config)
    }()
    
    private lazy var encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        return encoder
    }()
    
    private lazy var decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()
    
    // MARK: - Configuration
    
    func configure(apiKey: String, baseURL: String? = nil) {
        self.apiKey = apiKey
        if let baseURL = baseURL {
            self.baseURL = baseURL
        }
        KrevlLogger.debug("APIClient configured with endpoint: \(self.baseURL)")
    }
    
    // MARK: - API Methods
    
    /// Send batch of events to the server
    func sendEvents(_ events: [KrevlEvent]) async throws {
        guard !events.isEmpty else { return }
        
        let payload = EventBatchPayload(events: events)
        try await post(endpoint: "/v1/sdk/events", body: payload)
        
        KrevlLogger.debug("Sent \(events.count) events to server")
    }
    
    /// Send single feedback
    func sendFeedback(_ feedback: FeedbackPayload) async throws {
        try await post(endpoint: "/v1/sdk/feedback", body: feedback)
        KrevlLogger.debug("Sent feedback to server")
    }
    
    /// Get SDK configuration from server
    func getConfig() async throws -> SDKConfig {
        return try await get(endpoint: "/v1/sdk/config")
    }
    
    // MARK: - Private Methods
    
    private func post<T: Encodable>(endpoint: String, body: T) async throws {
        guard let apiKey = apiKey else {
            throw APIError.notConfigured
        }
        
        guard let url = URL(string: baseURL + endpoint) else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("Krevl-iOS/\(DeviceInfo.appVersion)", forHTTPHeaderField: "User-Agent")
        
        do {
            request.httpBody = try encoder.encode(body)
        } catch {
            throw APIError.encodingFailed(error)
        }
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        switch httpResponse.statusCode {
        case 200...299:
            return // Success
        case 401:
            throw APIError.unauthorized
        case 429:
            throw APIError.rateLimited
        case 500...599:
            throw APIError.serverError(httpResponse.statusCode)
        default:
            let message = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw APIError.requestFailed(httpResponse.statusCode, message)
        }
    }
    
    private func get<T: Decodable>(endpoint: String) async throws -> T {
        guard let apiKey = apiKey else {
            throw APIError.notConfigured
        }
        
        guard let url = URL(string: baseURL + endpoint) else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("Krevl-iOS/\(DeviceInfo.appVersion)", forHTTPHeaderField: "User-Agent")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw APIError.requestFailed(httpResponse.statusCode, String(data: data, encoding: .utf8) ?? "")
        }
        
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingFailed(error)
        }
    }
}

// MARK: - API Payloads

struct EventBatchPayload: Encodable {
    let events: [KrevlEvent]
}

struct FeedbackPayload: Encodable {
    let source: String
    let type: String?
    let rating: Int?
    let text: String?
    let screen: String?
    let context: String?
    let metadata: [String: AnyCodable]?
    let userId: String?
    let userProps: [String: AnyCodable]?
    let deviceModel: String?
    let osVersion: String?
    let appVersion: String?
}

struct SDKConfig: Decodable {
    let appId: String
    let appName: String
    let platform: String
    let config: ConfigSettings
    
    struct ConfigSettings: Decodable {
        let interventionEnabled: Bool
        let interventionThreshold: String
        let reviewFlowEnabled: Bool
    }
}

// MARK: - API Errors

enum APIError: LocalizedError {
    case notConfigured
    case invalidURL
    case invalidResponse
    case unauthorized
    case rateLimited
    case serverError(Int)
    case requestFailed(Int, String)
    case encodingFailed(Error)
    case decodingFailed(Error)
    
    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "Krevl SDK not configured. Call Krevl.configure(apiKey:) first."
        case .invalidURL:
            return "Invalid API URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .unauthorized:
            return "Invalid API key"
        case .rateLimited:
            return "Rate limited. Please try again later."
        case .serverError(let code):
            return "Server error: \(code)"
        case .requestFailed(let code, let message):
            return "Request failed (\(code)): \(message)"
        case .encodingFailed(let error):
            return "Failed to encode request: \(error.localizedDescription)"
        case .decodingFailed(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        }
    }
}

