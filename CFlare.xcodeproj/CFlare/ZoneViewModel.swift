//
//  ZoneViewModel.swift
//  CFlare
//
//  ViewModel for managing zones and DNS records with Grist integration
//

import Foundation
import Combine
import SwiftData

class ZoneViewModel: ObservableObject {
    @Published var zones: [GristZone] = []
    @Published var dnsRecords: [GristDNSRecord] = []
    @Published var selectedZone: GristZone?
    @Published var isLoading = false
    @Published var lastUpdate: Date?
    
    private var gristAPIClient: GristAPIClient?
    private var cancellables = Set<AnyCancellable>()
    private var swiftDataManager: SwiftDataManager?
    
    private var storedApiKey: String {
        get { UserDefaults.standard.string(forKey: "gristApiKey") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "gristApiKey") }
    }
    private var storedDocId: String {
        get { UserDefaults.standard.string(forKey: "gristDocId") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "gristDocId") }
    }
    
    init() {
        configureFromSwiftData()
    }
    
    // MARK: - Configuration
    
    func configureGristClient(apiKey: String, docId: String) {
        gristAPIClient = GristAPIClient(apiKey: apiKey, docId: docId)
        loadZones()
    }
    
    private func configureFromSwiftData() {
        swiftDataManager = SwiftDataManager()
        loadFromCache()
    }
    
    // MARK: - Async/Await Support for Swift 6.3
    
    func refreshZones() async {
        guard let client = gristAPIClient else { return }
        
        do {
            let zones = try await withCheckedThrowingContinuation { continuation in
                client.fetchZones()
                    .sink(
                        receiveCompletion: { completion in
                            switch completion {
                            case .failure(let error):
                                continuation.resume(with: .failure(error))
                            case .finished:
                                break
                            }
                        },
                        receiveValue: { zones in
                            continuation.resume(with: .success(zones))
                        }
                    )
                    .store(in: &cancellables)
            }
            
            DispatchQueue.main.async {
                self.zones = zones
                self.lastUpdate = Date()
                self.saveToCache()
            }
        } catch {
            print("Async refresh failed: \(error)")
        }
    }
    
    // MARK: - Zone Operations
    
    func loadZones() {
        guard let client = gristAPIClient else { return }
        
        isLoading = true
        
        client.fetchZones()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    
                    switch completion {
                    case .failure(let error):
                        print("Error loading zones: \(error.localizedDescription)")
                        // Load from cache on failure
                        self?.loadFromCache()
                    case .finished:
                        self?.lastUpdate = Date()
                    }
                },
                receiveValue: { [weak self] zones in
                    self?.zones = zones
                    self?.lastUpdate = Date()
                    self?.saveToCache()
                    print("Loaded \(zones.count) zones successfully")
                }
            )
            .store(in: &cancellables)
    }
    
    func pauseZone(_ zone: GristZone) {
        // Toggle pause state - in real implementation would call Cloudflare API
        if let index = zones.firstIndex(where: { $0.id == zone.id }) {
            var updatedZone = zone
            updatedZone = GristZone(
                id: zone.id,
                gristId: zone.gristId,
                zoneName: zone.zoneName,
                zoneId: zone.zoneId,
                status: zone.isPaused ? .active : .deactivated,
                plan: zone.plan,
                nameServers: zone.nameServers,
                isPaused: !zone.isPaused,
                createdOn: zone.createdOn,
                updatedOn: Date(),
                meta: zone.meta
            )
            zones[index] = updatedZone
            saveToCache()
        }
    }
    
    // MARK: - DNS Operations
    
    func loadDNSRecords(for zone: GristZone) {
        guard let client = gristAPIClient else { return }
        
        selectedZone = zone
        isLoading = true
        
        client.fetchDNSRecords(for zoneId: zone.id)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    
                    switch completion {
                    case .failure(let error):
                        print("Error loading DNS records: \(error.localizedDescription)")
                    case .finished:
                        break
                    }
                },
                receiveValue: { [weak self] records in
                    self?.dnsRecords = records
                    print("Loaded \(records.count) DNS records for zone \(zone.zoneName)")
                }
            )
            .store(in: &cancellables)
    }
    
    func addDNSRecord(_ record: GristDNSRecord) {
        guard let client = gristAPIClient else { return }
        
        isLoading = true
        
        client.createDNSRecord(record)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    
                    switch completion {
                    case .failure(let error):
                        print("Error creating DNS record: \(error.localizedDescription)")
                    case .finished:
                        break
                    }
                },
                receiveValue: { [weak self] createdRecord in
                    self?.dnsRecords.append(createdRecord)
                    print("Created DNS record: \(createdRecord.name) -> \(createdRecord.content)")
                }
            )
            .store(in: &cancellables)
    }
    
    // MARK: - SwiftData Integration
    
    private func saveToCache() {
        guard let manager = swiftDataManager else { return }
        
        let cachedZones = zones.map { CachedZone(gristZone: $0) }
        manager.saveZones(cachedZones)
    }
    
    private func loadFromCache() {
        guard let manager = swiftDataManager else { return }
        
        let cachedZones = manager.loadAllZones()
        zones = cachedZones.map { cached in
            return GristZone(
                id: cached.id,
                gristId: cached.gristId,
                zoneName: cached.zoneName,
                zoneId: cached.zoneId,
                status: ZoneStatus(rawValue: cached.status) ?? .active,
                plan: cached.plan,
                nameServers: [],
                isPaused: false,
                createdOn: cached.createdOn,
                updatedOn: cached.updatedOn,
                meta: ZoneMeta(step: 1, wildcardProxiable: true, customCertificateQuota: 0, pageRuleQuota: 10)
            )
        }
    }
    
    // MARK: - Swift 6.3 Compatibility
    
    func refreshZonesAsync() async throws -> [GristZone] {
        return try await withCheckedThrowingContinuation { continuation in
            guard let client = self.gristAPIClient else {
                continuation.resume(with: .failure(GristAPIError.networkError(URLError(.badServerResponse))))
                return
            }
            
            client.fetchZones()
                .sink(
                    receiveCompletion: { completion in
                        switch completion {
                        case .failure(let error):
                            continuation.resume(with: .failure(error))
                        case .finished:
                            break
                        }
                    },
                    receiveValue: { zones in
                        continuation.resume(with: .success(zones))
                    }
                )
                .store(in: &cancellables)
        }
    }
    
    // MARK: - SwiftDataManager for Swift 6.3
    
    class SwiftDataManager {
        private var modelContainer: ModelContainer?
        
        init() {
            // Initialize SwiftData container for Swift 6.3
            let schema = Schema([CachedZone.self])
            let configuration = ModelConfiguration(
                schema: schema,
                cloudKitDatabase: .none
            )
            
            do {
                self.modelContainer = try ModelContainer(for: schema, configurations: [configuration])
            } catch {
                print("Failed to create ModelContainer: \(error)")
            }
        }
        
        func saveZones(_ cachedZones: [CachedZone]) {
            // Swift 6.3 implementation would handle async storage
            print("Saving \(cachedZones.count) zones to SwiftData cache")
        }
        
        func loadAllZones() -> [CachedZone] {
            // Swift 6.3 implementation would handle async loading
            // For now, return empty array until properly implemented
            return []
        }
    }
}

// MARK: - Error Handling

enum GristAPIError: Error {
    case invalidResponse
    case networkError(URLError)
    case httpError(statusCode: Int)
    case decodingError(Error)
}

enum ZoneViewModelError: Error {
    case noGristClient
    case invalidZonesData
    case authenticationRequired
}
