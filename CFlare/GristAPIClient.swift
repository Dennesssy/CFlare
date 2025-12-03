//
//  GristAPIClient.swift
//  CloudflareDashboard
//
//  Handles all Grist table operations for Cloudflare data
//

import Foundation
import Combine

// Models representing Grist data structures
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
        case id = "zone_id"
        case gristId = "grist_id"
        case zoneName = "zone_name"
        case zoneId = "zone_id"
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

class GristAPIClient {
    private let baseURL: String
    private let apiKey: String
    private let docId: String
    
    // URLSession with proper configuration for mobile
    private let session: URLSession
    
    // Combine publishers for reactive data flow
    private var cancellables = Set<AnyCancellable>()
    
    init(apiKey: String, docId: String, baseURL: String = "https://api.getgrist.com") {
        self.apiKey = apiKey
        self.docId = docId
        self.baseURL = baseURL
        
        // Configure URLSession for optimal mobile performance
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        config.waitsForConnectivity = true
        config.allowsCellularAccess = true
        
        self.session = URLSession(configuration: config)
    }
    
    // MARK: - Authentication
    
    func authenticate(email: String, password: String) -> AnyPublisher<Bool, Error> {
        // This would call your auth endpoint
        // For demo, using Grist API key auth
        return Just(true)
            .setFailureType(Error.self)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Zones Operations
    
    func fetchZones() -> AnyPublisher<[GristZone], Error> {
        let url = URL(string: "\(baseURL)/api/docs/\(docId)/tables/cloudflare_zones/records")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        return session.dataTaskPublisher(for: request)
            .tryMap { data, response in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                
                guard 200...299 ~= httpResponse.statusCode else {
                    throw APIError.httpError(statusCode: httpResponse.statusCode)
                }
                
                return data
            }
            .decode(type: GristAPIResponse<GristZone>.self, decoder: JSONDecoder())
            .map { response in
                response.records.map { $0.fields }
            }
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
                    throw URLError(.badServerResponse)
                }
                
                guard 200...299 ~= httpResponse.statusCode else {
                    throw APIError.httpError(statusCode: httpResponse.statusCode)
                }
                
                return data
            }
            .decode(type: GristAPIResponse<GristZone>.self, decoder: JSONDecoder())
            .map { response in
                response.records.first?.fields
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - DNS Records Operations
    
    func fetchDNSRecords(forZone zoneId: String) -> AnyPublisher<[GristDNSRecord], Error> {
        let encodedFilter = #"[["zone_id","=","\#(zoneId)"]]"#.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let url = URL(string: "\(baseURL)/api/docs/\(docId)/tables/cloudflare_dns_records/records?filter=\(encodedFilter)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        return session.dataTaskPublisher(for: request)
            .tryMap { data, response in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                
                guard 200...299 ~= httpResponse.statusCode else {
                    throw APIError.httpError(statusCode: httpResponse.statusCode)
                }
                
                return data
            }
            .decode(type: GristAPIResponse<GristDNSRecord>.self, decoder: JSONDecoder())
            .map { response in
                response.records.map { $0.fields }
            }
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
                    throw URLError(.badServerResponse)
                }
                
                guard 200...299 ~= httpResponse.statusCode else {
                    throw APIError.httpError(statusCode: httpResponse.statusCode)
                }
                
                return data
            }
            .decode(type: GristAPIResponse<GristDNSRecord>.self, decoder: JSONDecoder())
            .compactMap { response in
                response.records.first?.fields
            }
            .eraseToAnyPublisher()
    }
    
    func updateDNSRecord(_ record: GristDNSRecord) -> AnyPublisher<GristDNSRecord, Error> {
        guard let gristId = record.gristId else {
            return Fail(error: APIError.invalidData)
                .eraseToAnyPublisher()
        }
        
        let url = URL(string: "\(baseURL)/api/docs/\(docId)/tables/cloudflare_dns_records/records/\(gristId)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody = [
            "fields": [
                "zone_id": record.zoneId,
                "type": record.type.rawValue,
                "name": record.name,
                "content": record.content,
                "ttl": record.ttl,
                "proxiable": record.proxiable,
                "proxied": record.proxied,
                "priority": record.priority ?? NSNull(),
                "locked": record.locked
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
        
        return session.dataTaskPublisher(for: request)
            .tryMap { data, response in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                
                guard 200...299 ~= httpResponse.statusCode else {
                    throw APIError.httpError(statusCode: httpResponse.statusCode)
                }
                
                return data
            }
            .decode(type: GristRecord<GristDNSRecord>.self, decoder: JSONDecoder())
            .compactMap { $0.fields }
            .eraseToAnyPublisher()
    }
    
    func deleteDNSRecord(recordId: String) -> AnyPublisher<Void, Error> {
        let encodedFilter = #"[["record_id","=","\#(recordId)"]]"#.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let url = URL(string: "\(baseURL)/api/docs/\(docId)/tables/cloudflare_dns_records/records?filter=\(encodedFilter)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        return session.dataTaskPublisher(for: request)
            .tryMap { data, response in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                
                guard 200...299 ~= httpResponse.statusCode else {
                    throw APIError.httpError(statusCode: httpResponse.statusCode)
                }
                
                return ()
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Analytics
    // Additional analytics and other Grist table operations can be added here
}

// MARK: - Error Handling

enum APIError: Error {
    case httpError(statusCode: Int)
    case invalidData
    case networkError(URLError)
    case decodingError(Error)
}

// MARK: - Date Decoding

extension JSONDecoder {
    static func createGristAPI() -> JSONDecoder {
        let decoder = JSONDecoder()
        
        // Grist uses ISO 8601 date format
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let dateString = try container.decode(String.self)
            
            // Handle Grist's specific date format
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime]
            
            if let date = formatter.date(from: dateString) {
                return date
            } else {
                // Try with microseconds
                formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                return formatter.date(from: dateString) ?? Date()
            }
        }
        
        return decoder
    }
}
