//
//  GristAPIClient.swift
//  CFlare
//
//  Handles all Grist table operations for Cloudflare data
//

import Foundation
import Combine

// MARK: - Grist Data Models

struct GristZone: Codable, Identifiable {
    let id: String
    let gristId: Int
    let zoneName: String
    let zoneId: String
    let status: ZoneStatus
    let plan: String
    let nameServers: [String]
    let isPaused: Bool
    let createdOn: Date
    let updatedOn: Date
    let meta: ZoneMeta
    
    enum CodingKeys: String, CodingKey {
        case id
        case gristId = "grist_id"
        case zoneName = "zone_name"
        case zoneId
        case status
        case plan
        case nameServers = "name_servers"
        case isPaused = "is_paused"
        case createdOn = "created_on"
        case updatedOn = "updated_on"
        case meta
    }
}

struct ZoneMeta: Codable {
    let step: Int
    let wildcardProxiable: Bool
    let customCertificateQuota: Int
    let pageRuleQuota: Int
    
    enum CodingKeys: String, CodingKey {
        case step
        case wildcardProxiable = "wildcard_proxiable"
        case customCertificateQuota = "custom_certificate_quota"
        case pageRuleQuota = "page_rule_quota"
    }
}

enum ZoneStatus: String, Codable {
    case active = "active"
    case pending = "pending"
    case moved = "moved"
    case deleted = "deleted"
    case deactivated = "deactivated"
}

struct GristDNSRecord: Codable, Identifiable {
    let id: String
    let gristId: Int
    let zoneId: String
    let recordId: String
    let type: DNSRecordType
    let name: String
    let content: String
    let ttl: Int
    let proxiable: Bool
    let proxied: Bool
    let priority: Int?
    let locked: Bool
    let createdOn: Date
    let modifiedOn: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case gristId = "grist_id"
        case zoneId = "zone_id"
        case recordId = "record_id"
        case type
        case name
        case content
        case ttl
        case proxiable
        case proxied
        case priority
        case locked
        case createdOn = "created_on"
        case modifiedOn = "modified_on"
    }
}

enum DNSRecordType: String, Codable, CaseIterable {
    case a = "A"
    case aaaa = "AAAA"
    case cname = "CNAME"
    case mx = "MX"
    case txt = "TXT"
    case ns = "NS"
    case ptr = "PTR"
    case srv = "SRV"
    case loc = "LOC"
    
    var iconName: String {
        switch self {
        case .a: return "network"
        case .aaaa: return "network"
        case .cname: return "link"
        case .mx: return "mail"
        case .txt: return "text.alignleft"
        case .ns: return "server.rack"
        default: return "doc.text"
        }
    }
}

struct GristAPIResponse<T: Codable>: Codable {
    let records: [GristRecord<T>]
}

struct GristRecord<T: Codable>: Codable {
    let id: Int
    let fields: T
}

// MARK: - Main API Client

class GristAPIClient {
    private let baseURL: String
    private let apiKey: String
    private let docId: String
    private let session: URLSession
    private var cancellables = Set<AnyCancellable>()
    
    init(apiKey: String, docId: String, baseURL: String = "https://api.getgrist.com") {
        self.apiKey = apiKey
        self.docId = docId
        self.baseURL = baseURL
        
        // Configure URLSession for optimal performance
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        config.waitsForConnectivity = true
        
        self.session = URLSession(configuration: config)
    }
    
    // MARK: - Authentication Validation
    
    func validateCredentials() -> AnyPublisher<Bool, Error> {
        return fetchZones()
            .map { zones in
                print("Validation successful - fetched \(zones.count) zones")
                return zones.count >= 0 // Always true for validation
            }
            .catch { error in
                print("Validation failed: \(error.localizedDescription)")
                return Just(false).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Zone Operations
    
    func fetchZones() -> AnyPublisher<[GristZone], Error> {
        let url = URL(string: "\(baseURL)/api/docs/\(docId)/tables/cloudflare_zones/records")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        return session.dataTaskPublisher(for: request)
            .tryMap { data, response in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw GristAPIError.invalidResponse
                }
                
                guard (200...299).contains(httpResponse.statusCode) else {
                    throw GristAPIError.httpError(statusCode: httpResponse.statusCode)
                }
                
                return data
            }
            .decode(type: GristAPIResponse<GristZone>.self, decoder: JSONDecoder())
            .map { response in
                response.records.map { $0.fields }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    func fetchZoneById(_ zoneId: String) -> AnyPublisher<GristZone?, Error> {
        let encodedFilter = #"[["zone_id","=","\#(zoneId)"]]"#.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let url = URL(string: "\(baseURL)/api/docs/\(docId)/tables/cloudflare_zones/records?filter=\(encodedFilter)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        return session.dataTaskPublisher(for: request)
            .tryMap { data, response in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw GristAPIError.invalidResponse
                }
                
                guard (200...299).contains(httpResponse.statusCode) else {
                    throw GristAPIError.httpError(statusCode: httpResponse.statusCode)
                }
                
                return data
            }
            .decode(type: GristAPIResponse<GristZone>.self, decoder: JSONDecoder())
            .map { response in
                response.records.first?.fields
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - DNS Records Operations
    
    func fetchDNSRecords(for zoneId: String) -> AnyPublisher<[GristDNSRecord], Error> {
        let encodedFilter = #"[["zone_id","=","\#(zoneId)"]]"#.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let url = URL(string: "\(baseURL)/api/docs/\(docId)/tables/cloudflare_dns_records/records?filter=\(encodedFilter)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        return session.dataTaskPublisher(for: request)
            .tryMap { data, response in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw GristAPIError.invalidResponse
                }
                
                guard (200...299).contains(httpResponse.statusCode) else {
                    throw GristAPIError.httpError(statusCode: httpResponse.statusCode)
                }
                
                return data
            }
            .decode(type: GristAPIResponse<GristDNSRecord>.self, decoder: JSONDecoder())
            .map { response in
                response.records.map { $0.fields }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    func createDNSRecord(_ record: GristDNSRecord) -> AnyPublisher<GristDNSRecord, Error> {
        let url = URL(string: "\(baseURL)/api/docs/\(docId)/tables/cloudflare_dns_records/records")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody = [
            "records": [["fields": [
                "zone_id": record.zoneId,
                "type": record.type.rawValue,
                "name": record.name,
                "content": record.content,
                "ttl": record.ttl,
                "proxiable": record.proxiable,
                "proxied": record.proxied,
                "priority": record.priority ?? NSNull(),
                "locked": record.locked
            ]]]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
        
        return session.dataTaskPublisher(for: request)
            .tryMap { data, response in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw GristAPIError.invalidResponse
                }
                
                guard (200...299).contains(httpResponse.statusCode) else {
                    throw GristAPIError.httpError(statusCode: httpResponse.statusCode)
                }
                
                return data
            }
            .decode(type: GristAPIResponse<GristDNSRecord>.self, decoder: JSONDecoder())
            .compactMap { response in
                response.records.first?.fields
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Error Handling
    
    enum GristAPIError: Error, LocalizedError {
        case invalidResponse
        case httpError(statusCode: Int)
        case networkError(URLError)
        case decodingError(Error)
        
        var errorDescription: String? {
            switch self {
            case .invalidResponse:
                return "Invalid response from Grist API"
            case .httpError(let statusCode):
                return "HTTP error: \(statusCode)"
            case .networkError(let urlError):
                return "Network error: \(urlError.localizedDescription)"
            case .decodingError(let error):
                return "Decoding error: \(error.localizedDescription)"
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func buildRequest(url: String, method: String = "GET") -> URLRequest<tool_call> {
        let url = URL(string: "\(url)")!
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return request
    }
}

// MARK: - Authentication Manager

class AuthManager: ObservableObject {
    @Published var isAuthenticated = false
    @Published var gristApiKey: String?
    @Published var gristDocId: String?
    @Published var showSettings = false
    @Published var showSignIn = false
    
    private var storedApiKey: String {
        get { UserDefaults.standard.string(forKey: "gristApiKey") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "gristApiKey") }
    }
    private var storedDocId: String {
        get { UserDefaults.standard.string(forKey: "gristDocId") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "gristDocId") }
    }
    private var authenticatedStorage: Bool {
        get { UserDefaults.standard.bool(forKey: "isAuthenticated") }
        set { UserDefaults.standard.set(newValue, forKey: "isAuthenticated") }
    }
    
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        self.isAuthenticated = authenticatedStorage
        self.gristApiKey = storedApiKey
        self.gristDocId = storedDocId
    }
    
    func login(apiKey: String, docId: String, userId: String = "demo") -> Bool {
        // Validate credentials with Grist API
        let client = GristAPIClient(apiKey: apiKey, docId: docId)
        
        var isValid = false
        
        client.validateCredentials()
            .sink(
                receiveCompletion: { completion in
                    switch completion {
                    case .failure(let error):
                        print("Login validation failed: \(error)")
                        return
                    case .finished:
                        break
                    }
                },
                receiveValue: { valid in
                    DispatchQueue.main.async {
                        if valid {
                            self.gristApiKey = apiKey
                            self.gristDocId = docId
                            self.storedApiKey = apiKey
                            self.storedDocId = docId
                            self.isAuthenticated = true
                            self.authenticatedStorage = true
                            isValid = true
                        } else {
                            print("Invalid Grist credentials")
                            isValid = false
                        }
                    }
                }
            )
            .store(in: &cancellables)
        
        // Return current status immediately (for UI updates)
        return isAuthenticated
    }
    
    func logout() {
        gristApiKey = nil
        gristDocId = nil
        storedApiKey = ""
        storedDocId = ""
        isAuthenticated = false
        authenticatedStorage = false
        print("User logged out")
    }
    
    func getGristClient() -> GristAPIClient? {
        guard let apiKey = gristApiKey, let docId = gristDocId else {
            return nil
        }
        return GristAPIClient(apiKey: apiKey, docId: docId)
    }
}

// MARK: - SwiftData Model for Offline Caching

@Model
class CachedZone: Identifiable {
    var id: String
    var zoneName: String
    var zoneId: String
    var status: String
    var plan: String
    var createdOn: Date
    var updatedOn: Date
    var isCached: Bool = true
    var gristId: Int
    
    init(gristZone: GristZone) {
        self.id = gristZone.id
        self.zoneName = gristZone.zoneName
        self.zoneId = gristZone.zoneId
        self.status = gristZone.status.rawValue
        self.plan = gristZone.plan
        self.createdOn = gristZone.createdOn
        self.updatedOn = gristZone.updatedOn
        self.gristId = gristZone.gristId
    }
}
