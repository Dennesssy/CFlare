//
//  CloudflareAPITests.swift
//  CFlareTests
//
//  Created: added tests for CloudflareAPI (mock session + token provider).
//

import Testing
@testable import CFlare
import Foundation

struct CloudflareAPITests {

    // Mock NetworkSession that returns pre-configured data and response.
    struct MockSession: NetworkSession {
        let dataToReturn: Data
        let responseToReturn: URLResponse

        func data(for request: URLRequest) async throws -> (Data, URLResponse) {
            return (dataToReturn, responseToReturn)
        }
    }

    // Mock TokenProvider to inject tokens without touching Keychain.
    struct MockTokenProvider: TokenProvider {
        let token: String?
        let accountId: String?
    }

    @Test("getWorkers should decode workers successfully") func testGetWorkersSuccess() async throws {
        // Prepare a minimal JSON payload matching WorkersListResponse
        let json: [String: Any] = [
            "result": [
                [
                    "id": "my-worker",
                    "created_on": "2024-01-01T12:00:00Z",
                    "usage_model": "unbound"
                ]
            ]
        ]
        let data = try JSONSerialization.data(withJSONObject: json, options: [])
        let response = HTTPURLResponse(url: URL(string: "https://api.cloudflare.com")!, statusCode: 200, httpVersion: nil, headerFields: nil)!

        let session = MockSession(dataToReturn: data, responseToReturn: response)
        let tokenProvider = MockTokenProvider(token: "test-token", accountId: "acct-123")
        let api = CloudflareAPI(session: session, tokenProvider: tokenProvider)

        try await api.getWorkers()

        #expect(api.workers.count == 1, "We should have decoded one worker")
        #expect(api.workers.first?.name == "my-worker")
    }

    @Test("getWorkers maps 401 to an unauthorized message") func testGetWorkersUnauthorized() async throws {
        let body = """
        {"success":false,"errors":[{"code":10000,"message":"Authentication error"}]}
        """
        let data = Data(body.utf8)
        let response = HTTPURLResponse(url: URL(string: "https://api.cloudflare.com")!, statusCode: 401, httpVersion: nil, headerFields: nil)!

        let session = MockSession(dataToReturn: data, responseToReturn: response)
        let tokenProvider = MockTokenProvider(token: "bad-token", accountId: "acct-123")
        let api = CloudflareAPI(session: session, tokenProvider: tokenProvider)

        try await api.getWorkers()

        #expect(api.workersErrorMessage?.contains("Unauthorized") == true)
    }

}
