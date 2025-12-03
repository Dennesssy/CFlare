//
//  ZoneViewModel.swift
//  CloudflareDashboard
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
    
    // Authentication
    @Published var isAuthenticated = false
    @AppStorage("gristApiKey") private var storedApiKey: String = ""
    @AppStorage("gristDocId") private var storedDocId: String = ""
    
    init() {
        configureFromStorage()
    }
    
    // MARK: - Configuration
    
    func configureGristClient(apiKey: String, docId: String) {
        storedApiKey = apiKey
        storedDocId = docId
        gristAPIClient = GristAPIClient(apiKey: apiKey, docId: docId)
    }
    
    private func configureFromStorage() {
        if !storedApiKey.isEmpty && !storedDocId.isEmpty {
            gristAPIClient = GristAPIClient(apiKey: storedApiKey, docId: storedDocId)
            isAuthenticated = true
        }
    }
    
    // MARK: - Zone Operations
    
    func loadZones() {
        guard let client = gristAPIClient else { return }
        
        isLoading = true
        
        client.fetchZones()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    self.isLoading = false
                    
                    switch completion {
                    case .failure(let error):
                        print("Error loading zones: \(error.localizedDescription)")
                    case .finished:
                        self.lastUpdate = Date()
                    }
                },
                receiveValue: { zones in
                    self.zones = zones
                    self.lastUpdate = Date()
                    print("Loaded \(zones.count) zones successfully")
                }
            )
            .store(in: &cancellables)
    }
    
    func refreshZones() async {
        guard let client = gristAPIClient else {
            print("No Grist API client configured")
            return
        }
        
        do {
            let zones = try await client.fetchZones()
                .values
                .timeout(.seconds(30), scheduler: DispatchQueue.main)
                .single()
            
            DispatchQueue.main.async {
                self.zones = zones
                self.lastUpdate = Date()
                print("Refreshed zones successfully")
            }
        } catch {
            print("Error refreshing zones: \(error.localizedDescription)")
        }
    }
    
    func addZone(name: String, completion: @escaping (Result<Void, Error>) -> Void) {
        // In a real implementation, this would call the Cloudflare API
        // to add the zone, then sync with Grist
        completion(.success(()))
    }
    
    func pauseZone(_ zone: GristZone) {
        // Toggle pause state - in real implementation would call Cloudflare API
        if let index = zones.firstIndex(where: { $0.id == zone.id }) {
            zones[index] = GristZone(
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
        }
    }
    
    // MARK: - DNS Operations
    
    func loadDNSRecords(for zone: GristZone) {
        guard let client = gristAPIClient else { return }
        
        selectedZone = zone
        isLoading = true
        
        client.fetchDNSRecords(forZone: zone.id)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    self.isLoading = false
                    
                    switch completion {
                    case .failure(let error):
                        print("Error loading DNS records: \(error.localizedDescription)")
                    case .finished:
                        break
                    }
                },
                receiveValue: { records in
                    self.dnsRecords = records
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
                receiveCompletion: { completion in
                    self.isLoading = false
                    
                    switch completion {
                    case .failure(let error):
                        print("Error creating DNS record: \(error.localizedDescription)")
                    case .finished:
                        break
                    }
                },
                receiveValue: { createdRecord in
                    self.dnsRecords.append(createdRecord)
                    print("Created DNS record: \(createdRecord.name) -> \(createdRecord.content)")
                }
            )
            .store(in: &cancellables)
    }
    
    func updateDNSRecord(_ record: GristDNSRecord) {
        guard let client = gristAPIClient else { return }
        
        isLoading = true
        
        client.updateDNSRecord(record)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    self.isLoading = false
                    
                    switch completion {
                    case .failure(let error):
                        print("Error updating DNS record: \(error.localizedDescription)")
                    case .finished:
                        break
                    }
                },
                receiveValue: { updatedRecord in
                    if let index = self.dnsRecords.firstIndex(where: { $0.recordId == updatedRecord.recordId }) {
                        self.dnsRecords[index] = updatedRecord
                    }
                    print("Updated DNS record: \(updatedRecord.name)")
                }
            )
            .store(in: &cancellables)
    }
    
    func deleteDNSRecord(_ record: GristDNSRecord) {
        guard let client = gristAPIClient else { return }
        
        isLoading = true
        
        client.deleteDNSRecord(recordId: record.recordId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { completion in
                    self.isLoading = false
                    
                    switch completion {
                    case .failure(let error):
                        print("Error deleting DNS record: \(error.localizedDescription)")
                    case .finished:
                        break
                    }
                },
                receiveValue: {
                    self.dnsRecords.removeAll { $0.recordId == record.recordId }
                    print("Deleted DNS record: \(record.name)")
                }
            )
            .store(in: &cancellables)
    }
    
    // MARK: - Sync Operations
    
    func syncLocalData() {
        // Save the current zones to local SwiftData for offline access
        // Implementation would go here
    }
    
    func refreshFromCache() {
        // Load from SwiftData if available
        // Implementation would go here
    }
    
    // MARK: - Error Handling
    
    func handleError(_ error: Error) {
        print("Error: \(error.localizedDescription)")
        // Could show alerts, notifications, etc.
    }
}
