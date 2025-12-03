//
//  CloudflareDashboardApp.swift
//  CloudflareDashboard
//
//  SwiftUI Cloudflare Dashboard with Grist Table Integration
//

import SwiftUI
import SwiftData

@main
struct CloudflareDashboardApp: App {
    @StateObject private var authManager = AuthManager()
    
    var body: some Scene {
        WindowGroup {
            Group {
                if authManager.isAuthenticated {
                    MainTabView()
                        .environmentObject(authManager)
                } else {
                    LoginView()
                        .environmentObject(authManager)
                }
            }
        }
        .modelContainer(sharedModelContainer)
    }
    
    private var sharedModelContainer: ModelContainer = {
        let schema = Schema([CachedZone.self])
        let configuration = ModelConfiguration(
            schema: schema,
            cloudKitDatabase: .none // We'll handle sync separately
        )
        
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
}
