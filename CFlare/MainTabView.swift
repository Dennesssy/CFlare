//
//  MainTabView.swift
//  CloudflareDashboard
//
//  Main tab navigation for the SwiftUI Cloudflare Dashboard
//

import SwiftUI
import SwiftData

struct MainTabView: View {
    @EnvironmentObject var authManager: AuthManager
    @StateObject private var zoneViewModel = ZoneViewModel()
    
    var body: some View {
        TabView {
            // Zones Tab
            ZonesOverviewView()
                .tabItem {
                    Label("Zones", systemImage: "globe")
                }
                .environmentObject(zoneViewModel)
            
            // DNS Management Tab
            DNSManagementView()
                .tabItem {
                    Label("DNS", systemImage: "network")
                }
                .environmentObject(zoneViewModel)
            
            // Analytics Tab
            AnalyticsOverviewView()
                .tabItem {
                    Label("Analytics", systemImage: "chart.line.uptrend.xyaxis")
                }
            
            // Settings Tab
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
        .accentColor(.orange) // Cloudflare brand color
        .navigationBarBackButtonHidden(true)
        .onAppear {
            if let gristApiKey = authManager.gristApiKey,
               let docId = authManager.gristDocId {
                zoneViewModel.configureGristClient(apiKey: gristApiKey, docId: docId)
                zoneViewModel.loadZones()
            }
        }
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
    
    init(zone: GristZone) {
        self.id = zone.id
        self.zoneName = zone.zoneName
        self.zoneId = zone.zoneId
        self.status = zone.status.rawValue
        self.plan = zone.plan
        self.createdOn = zone.createdOn
        self.updatedOn = zone.updatedOn
    }
}

