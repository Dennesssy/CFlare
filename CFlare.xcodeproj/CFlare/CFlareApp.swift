//
//  CFlareApp.swift
//  CFlare
//
//  macOS Cloudflare Dashboard with Grist Integration
//

import SwiftUI
import SwiftData

@main
struct CFlareApp: App {
    @StateObject private var authManager = AuthManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authManager)
        }
        .modelContainer(sharedModelContainer)
        
        // macOS: Menu bar extra for quick zone status
        MenuBarExtra {
            MenuBarView()
                .environmentObject(authManager)
        } label: {
            Label("CFlare", systemImage: "cloud.fill")
                .renderingMode(.template)
        }
        .menuBarExtraStyle(.menu)
    }
    
    private var sharedModelContainer: ModelContainer = {
        let schema = Schema([CachedZone.self])
        let configuration = ModelConfiguration(
            schema: schema,
            cloudKitDatabase: .none
        )
        
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
}

struct ContentView: View {
    @EnvironmentObject var authManager: AuthManager
    
    var body: some View {
        Group {
            if authManager.isAuthenticated {
                MainDashboardView()
                    .frame(minWidth: 1000, minHeight: 700)
            } else {
                AuthenticationView()
                    .frame(minWidth: 400, minHeight: 450)
            }
        }
    }
}

struct MenuBarView: View {
    @EnvironmentObject var authManager: AuthManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if authManager.isAuthenticated {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "cloud.fill")
                            .foregroundColor(.orange)
                        
                        Text("CFlare")
                            .font(.headline)
                        
                        Spacer()
                    }
                    
                    Divider()
                    
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 6, height: 6)
                            
                            Text("Connected")
                                .font(.caption)
                            
                            Spacer()
                            
                            Text("5 zones")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Divider()
                
                Button("Open Dashboard") {
                    NSApp.activate(ignoringOtherApps: true)
                }
                .buttonStyle(PlainButtonStyle())
                
                Button("Sign Out") {
                    authManager.logout()
                }
                .foregroundColor(.red)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("CFlare Dashboard")
                        .font(.headline)
                    
                    Text("Not connected")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Divider()
                
                Button("Sign In") {
                    NSApp.activate(ignoringOtherApps: true)
                }
            }
        }
        .padding()
        .frame(width: 180)
    }
}
