//
//  CloudflareAPI.swift
//  CFlare
//
//  Updated: improvements for testability, URL construction fix, typed errors,
//  token provider abstraction, and robust decoding.
//

import Foundation
import SwiftUI
import Combine

// MARK: - NetworkSession Protocol (for testability)
protocol NetworkSession {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: NetworkSession {
    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await self.data(for: request, delegate: nil)
    }
}

// MARK: - TokenProvider Protocol (for testability / decoupling from Keychain)
protocol TokenProvider {
    var token: String? { get }
    var accountId: String? { get }
}

struct DefaultTokenProvider: TokenProvider {
    var token: String? { KeychainHelper.read() }
    var accountId: String? { KeychainHelper.readAccountId() }
}

// MARK: - API Error
enum APIError: Error, LocalizedError {
    case missingToken
    case invalidURL
    case http(status: Int, message: String?)
    case decoding(Error)
    case network(Error)

    var errorDescription: String? {
        switch self {
        case .missingToken:
            return "API token or account ID is not set."
        case .invalidURL:
            return "Invalid URL."
        case .http(let status, let message):
            // Avoid exposing raw bodies to users; provide friendly messages for common statuses.
            switch status {
            case 401:
                return "Unauthorized (401). Your API token may be invalid or revoked."
            case 403:
                return "Forbidden (403). Your token may not have access to this resource."
            case 404:
                return "Not found (404)."
            case 429:
                return "Rate limited (429). Please try again later."
            default:
                return message ?? "HTTP \(status)."
            }
        case .decoding(let e):
            return "Failed to decode response: \(e.localizedDescription)"
        case .network(let e):
            return "Network error: \(e.localizedDescription)"
        }
    }
}

// MARK: - Data Models

struct Worker: Codable, Identifiable, Hashable {
    let name: String
    let createdAt: Date?
    let usageModel: String?

    var id: String { name }
}

struct WorkersListResponse: Codable {
    let result: [WorkerInfo]?

    struct WorkerInfo: Codable {
        let id: String
        let createdOn: Date?
        let usageModel: String?

        enum CodingKeys: String, CodingKey {
            case id
            case createdOn = "created_on"
            case usageModel = "usage_model"
        }
    }
}

struct Zone: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let status: String
    let plan: Plan?
    let createdOn: Date?

    struct Plan: Codable, Hashable {
        let name: String
    }

    enum CodingKeys: String, CodingKey {
        case id, name, status, plan
        case createdOn = "created_on"
    }
}

struct ZonesResponse: Codable {
    let result: [Zone]
}

struct Deployment: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let url: String
    let created: Double
    let state: String
    let creator: Creator
    let meta: Meta?

    struct Creator: Codable, Hashable {
        let username: String
    }

    struct Meta: Codable, Hashable {
        let githubCommitAuthorName: String?
        let githubCommitRef: String?
        let githubCommitMessage: String?
    }
}

struct DeploymentsResponse: Codable {
    let result: [Deployment]?
}

struct DeploymentResponse: Codable {
    let result: Deployment
}

// Analytics Models
struct WorkerMetrics: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let value: Double
    let color: Color
}

struct WebMetrics: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let value: Double
    let color: Color
}

struct R2Metrics: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let value: Double
    let color: Color
}

struct D1Metrics: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let value: Double
    let color: Color
}

// MARK: - API Client
@MainActor
class CloudflareAPI: ObservableObject {
    private let baseUrl = "https://api.cloudflare.com/client/v4" // ensure preserved when building requests

    // Dependency-injected collaborators (for testability)
    private let session: NetworkSession
    private let tokenProvider: TokenProvider

    // Published state
    @Published var workers: [Worker] = []
    @Published var zones: [Zone] = []
    @Published var workerMetrics: [WorkerMetrics] = []
    @Published var webMetrics: [WebMetrics] = []
    @Published var r2Metrics: [R2Metrics] = []
    @Published var d1Metrics: [D1Metrics] = []

    // Loading states
    @Published private(set) var isLoadingWorkers: Bool = false
    @Published private(set) var isLoadingZones: Bool = false
    @Published private(set) var isLoadingAnalytics: Bool = false

    // Error messages (user-facing)
    @Published var workersErrorMessage: String?
    @Published var zonesErrorMessage: String?
    @Published var analyticsErrorMessage: String?

    // Back-compat generic states (kept for existing UI bindings)
    @Published var isLoading: Bool = false {
        didSet { /* kept for back-compat; we also update it from individual flags */ }
    }
    @Published var errorMessage: String? {
        didSet { /* back-compat */ }
    }

    // Computed combined loading state
    private func recalcLoading() {
        isLoading = isLoadingWorkers || isLoadingZones || isLoadingAnalytics
    }

    // MARK: - Init
    init(session: NetworkSession = URLSession.shared, tokenProvider: TokenProvider = DefaultTokenProvider()) {
        self.session = session
        self.tokenProvider = tokenProvider
    }

    // MARK: - Public helpers
    func logout() {
        if KeychainHelper.delete() == errSecSuccess {
            clearState()
        } else {
            // Even if delete failed, clear in-memory state to avoid leaking info
            clearState()
        }
    }

    private func clearState() {
        self.workers = []
        self.zones = []
        self.workerMetrics = []
        self.webMetrics = []
        self.r2Metrics = []
        self.d1Metrics = []

        self.isLoadingWorkers = false
        self.isLoadingZones = false
        self.isLoadingAnalytics = false

        self.workersErrorMessage = nil
        self.zonesErrorMessage = nil
        self.analyticsErrorMessage = nil

        self.isLoading = false
        self.errorMessage = nil
    }

    // MARK: - Request building
    private func createRequest(path: String, queryItems: [URLQueryItem] = []) throws -> URLRequest {
        guard let token = tokenProvider.token, !token.isEmpty,
              let accountId = tokenProvider.accountId, !accountId.isEmpty else {
            throw APIError.missingToken
        }

        // Ensure path starts with "/"
        let normalizedPath = path.hasPrefix("/") ? path : "/" + path

        // Build absolute URL by appending the path to baseUrl to preserve "/client/v4"
        guard let url = URL(string: baseUrl + normalizedPath) else {
            throw APIError.invalidURL
        }

        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        if !queryItems.isEmpty {
            components?.queryItems = queryItems
        }

        guard let finalURL = components?.url else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: finalURL)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return request
    }

    private func validateHTTPResponse(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { return }
        guard (200...299).contains(http.statusCode) else {
            // For debugging we can log a snippet but do not expose raw body to user-facing message.
            #if DEBUG
            let bodySnippet = String(data: data, encoding: .utf8) ?? ""
            if !bodySnippet.isEmpty {
                NSLog("CloudflareAPI HTTP \(http.statusCode) body: \(bodySnippet)")
            }
            #endif

            // Try to extract a short message from the body if available (debug only)
            let message: String?
            #if DEBUG
            message = String(data: data, encoding: .utf8)
            #else
            message = nil
            #endif

            throw APIError.http(status: http.statusCode, message: message)
        }
    }

    // MARK: - Decoders
    private static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom { decoder -> Date in
            let container = try decoder.singleValueContainer()
            let dateStr = try container.decode(String.self)
            if let d = Self.isoFormatter.date(from: dateStr) { return d }
            if let t = Double(dateStr) { return Date(timeIntervalSince1970: t) }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid date: \(dateStr)")
        }
        return decoder
    }

    // MARK: - API Methods

    func getWorkers() async {
        guard !isLoadingWorkers else { return }

        isLoadingWorkers = true
        recalcLoading()
        workersErrorMessage = nil
        errorMessage = nil

        do {
            // path expects account id in the URL
            let account = tokenProvider.accountId ?? ""
            let request = try createRequest(path: "/accounts/\(account)/workers/scripts")

            let (data, response) = try await session.data(for: request)
            try validateHTTPResponse(response, data: data)

            let decoder = makeDecoder()
            let decoded = try decoder.decode(WorkersListResponse.self, from: data)
            self.workers = (decoded.result ?? []).map { info in
                Worker(name: info.id, createdAt: info.createdOn, usageModel: info.usageModel)
            }
        } catch let apiErr as APIError {
            let msg = apiErr.errorDescription
            self.workersErrorMessage = msg
            self.errorMessage = msg
        } catch let err as DecodingError {
            let apiError = APIError.decoding(err)
            self.workersErrorMessage = apiError.errorDescription
            self.errorMessage = apiError.errorDescription
        } catch {
            let apiErr = APIError.network(error)
            self.workersErrorMessage = apiErr.errorDescription
            self.errorMessage = apiErr.errorDescription
        }

        isLoadingWorkers = false
        recalcLoading()
    }

    func getZones() async {
        guard !isLoadingZones else { return }

        isLoadingZones = true
        recalcLoading()
        zonesErrorMessage = nil
        errorMessage = nil

        do {
            let request = try createRequest(path: "/zones")
            let (data, response) = try await session.data(for: request)
            try validateHTTPResponse(response, data: data)

            let decoder = makeDecoder()
            let decoded = try decoder.decode(ZonesResponse.self, from: data)
            self.zones = decoded.result
        } catch let apiErr as APIError {
            let msg = apiErr.errorDescription
            self.zonesErrorMessage = msg
            self.errorMessage = msg
        } catch let err as DecodingError {
            let apiError = APIError.decoding(err)
            self.zonesErrorMessage = apiError.errorDescription
            self.errorMessage = apiError.errorDescription
        } catch {
            let apiErr = APIError.network(error)
            self.zonesErrorMessage = apiErr.errorDescription
            self.errorMessage = apiErr.errorDescription
        }

        isLoadingZones = false
        recalcLoading()
    }

    func getWorkerAnalytics() async {
        guard !isLoadingAnalytics else { return }

        isLoadingAnalytics = true
        recalcLoading()
        analyticsErrorMessage = nil

        // For now generate mock analytics data.
        // In the future replace with calls to Cloudflare Analytics Engine with token/accountId.
        generateWorkerMetrics()
        generateWebMetrics()
        generateR2Metrics()
        generateD1Metrics()

        isLoadingAnalytics = false
        recalcLoading()
    }

    // MARK: - Deployment Methods

    func getDeployments(for workerName: String) async -> [Deployment]? {
        guard !isLoadingAnalytics else { return nil }

        isLoadingAnalytics = true
        recalcLoading()
        analyticsErrorMessage = nil

        do {
            guard let accountId = tokenProvider.accountId, !accountId.isEmpty else {
                throw APIError.missingToken
            }

            let request = try createRequest(
                path: "/accounts/\(accountId)/workers/scripts/\(workerName)/deployments"
            )

            let (data, response) = try await session.data(for: request)
            try validateHTTPResponse(response, data: data)

            let decoder = makeDecoder()
            let decoded = try decoder.decode(DeploymentsResponse.self, from: data)
            return decoded.result ?? []
        } catch let apiErr as APIError {
            analyticsErrorMessage = apiErr.errorDescription
            errorMessage = apiErr.errorDescription
            return nil
        } catch let err as DecodingError {
            let apiError = APIError.decoding(err)
            analyticsErrorMessage = apiError.errorDescription
            errorMessage = apiError.errorDescription
            return nil
        } catch {
            let apiErr = APIError.network(error)
            analyticsErrorMessage = apiErr.errorDescription
            errorMessage = apiErr.errorDescription
            return nil
        }
    }

    func deployWorker(workerName: String, script: String) async -> Deployment? {
        guard !isLoadingAnalytics else { return nil }

        isLoadingAnalytics = true
        recalcLoading()
        analyticsErrorMessage = nil

        do {
            guard let accountId = tokenProvider.accountId, !accountId.isEmpty else {
                throw APIError.missingToken
            }

            let request = try createRequest(
                path: "/accounts/\(accountId)/workers/scripts/\(workerName)/deployments"
            )
            request.httpMethod = "POST"
            request.httpBody = try JSONEncoder().encode(["script": script])

            let (data, response) = try await session.data(for: request)
            try validateHTTPResponse(response, data: data)

            let decoder = makeDecoder()
            let decoded = try decoder.decode(DeploymentResponse.self, from: data)
            return decoded.result
        } catch let apiErr as APIError {
            analyticsErrorMessage = apiErr.errorDescription
            errorMessage = apiErr.errorDescription
            return nil
        } catch let err as DecodingError {
            let apiError = APIError.decoding(err)
            analyticsErrorMessage = apiError.errorDescription
            errorMessage = apiError.errorDescription
            return nil
        } catch {
            let apiErr = APIError.network(error)
            analyticsErrorMessage = apiErr.errorDescription
            errorMessage = apiErr.errorDescription
            return nil
        }
    }

    // MARK: - Mock analytics generators (kept)
    private func generateWorkerMetrics() {
        self.workerMetrics = [
            WorkerMetrics(name: "Requests", value: Double.random(in: 1000...10000), color: .blue),
            WorkerMetrics(name: "Errors", value: Double.random(in: 10...500), color: .red),
            WorkerMetrics(name: "CPU Time", value: Double.random(in: 5...50), color: .orange),
            WorkerMetrics(name: "Memory", value: Double.random(in: 10...100), color: .purple)
        ]
    }

    private func generateWebMetrics() {
        self.webMetrics = [
            WebMetrics(name: "Page Views", value: Double.random(in: 5000...50000), color: .blue),
            WebMetrics(name: "Visitors", value: Double.random(in: 1000...10000), color: .green),
            WebMetrics(name: "Load Time", value: Double.random(in: 0.5...3.0), color: .orange),
            WebMetrics(name: "Cache Hit", value: Double.random(in: 70...99), color: .purple)
        ]
    }

    private func generateR2Metrics() {
        self.r2Metrics = [
            R2Metrics(name: "Operations", value: Double.random(in: 10000...100000), color: .blue),
            R2Metrics(name: "Stored", value: Double.random(in: 1...100), color: .green),
            R2Metrics(name: "Egress", value: Double.random(in: 0.1...10), color: .orange),
            R2Metrics(name: "Ingress", value: Double.random(in: 0.1...10), color: .purple)
        ]
    }

    private func generateD1Metrics() {
        self.d1Metrics = [
            D1Metrics(name: "Queries", value: Double.random(in: 1000...10000), color: .blue),
            D1Metrics(name: "Rows Read", value: Double.random(in: 10000...100000), color: .green),
            D1Metrics(name: "Rows Written", value: Double.random(in: 1000...10000), color: .orange),
            D1Metrics(name: "Duration", value: Double.random(in: 1...50), color: .purple)
        ]
    }
}
