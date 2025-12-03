//
//  MacOSMainView.swift
//  CloudflareDashboard
//
//  macOS-optimized main interface for Swift 6.3
//

import SwiftUI
import Foundation

struct MacOSMainView: View {
    @EnvironmentObject var authManager: AuthManager
    @StateObject private var zoneViewModel = ZoneViewModel()
    @State private var selectedZone: GristZone?
    @State private var sidebarCollapsed = false
    @State private var windowSize = CGSize(width: 1200, height: 800)
    
    var body: some View {
        NavigationView {
            HStack(spacing: 0) {
                // Sidebar - collapsible for macOS
                if !sidebarCollapsed {
                    Sidebar()
                        .frame(width: 280)
                        .frame(maxHeight: .infinity)
                        .background(Color(NSColor.controlBackgroundColor))
                }
                
                // Main Content Area
                VStack(spacing: 0) {
                    // Toolbar for macOS
                    ToolbarView()
                        .background(Color(NSColor.windowBackgroundColor))
                        .overlay(Divider(), alignment: .bottom)
                    
                    // Content
                    if selectedZone != nil {
                        ZoneDetailView(zoneId: selectedZone!.id)
                            .environmentObject(zoneViewModel)
                    } else if authManager.isAuthenticated {
                        WelcomeView()
                            .environmentObject(zoneViewModel)
                    } else {
                        MacOSEmptyStateView()
                    }
                }
            }
        }
        .frame(width: windowSize.width, height: windowSize.height)
        .frame(minWidth: 1000, minHeight: 700)
        .navigationTitle("Cloudflare Dashboard")
        .onAppear {
            configureGristConnection()
        }
    }
    
    private func configureGristConnection() {
        if let apiKey = authManager.gristApiKey,
           let docId = authManager.gristDocId {
            zoneViewModel.configureGristClient(apiKey: apiKey, docId: docId)
            zoneViewModel.loadZones()
        }
    }
}

// MARK: - Sidebar for macOS

struct Sidebar: View {
    @EnvironmentObject var zoneViewModel: ZoneViewModel
    @State private var selectedFilter = "active"
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Zones")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Button(action: {
                        zoneViewModel.loadZones()
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12))
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                
                // Filter controls
                Picker("Filter", selection: $selectedFilter) {
                    Text("All").tag("all")
                    Text("Active").tag("active")
                    Text("Paused").tag("paused")
                }
                .pickerStyle(SegmentedPickerStyle())
                .controlSize(.small)
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            // Zone List
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(filteredZones) { zone in
                        ZoneSidebarItem(zone: zone) {
                            // Zone selection logic would go here
                        }
                    }
                }
                .padding(.horizontal, 8)
            }
            
            // Footer with stats
            VStack(spacing: 8) {
                Divider()
                
                HStack {
                    Text("\(zoneViewModel.zones.count) zones")
                        .font(.caption)
                    
                    Spacer()
                    
                    if zoneViewModel.isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.top, 8)
        }
    }
    
    private var filteredZones: [GristZone] {
        switch selectedFilter {
        case "active":
            return zoneViewModel.zones.filter { $0.status == .active }
        case "paused":
            return zoneViewModel.zones.filter { $0.isPaused }
        default:
            return zoneViewModel.zones
        }
    }
}

// MARK: - macOS Toolbar

struct ToolbarView: View {
    @EnvironmentObject var authManager: AuthManager
    
    var body: some View {
        HStack {
            // Quick actions
            HStack(spacing: 8) {
                Button("Add Zone") {
                    // Add zone dialog
                }
                .buttonStyle(LinkButtonStyle())
                
                Button("Settings") {
                    // Show settings
                    authManager.showSettings = true
                }
                .buttonStyle(LinkButtonStyle())
            }
            
            Spacer()
            
            // Search
            HStack(spacing: 8) {
                TextField("Search zones", text: .constant(""))
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 200)
                
                // User info
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 10, height: 10)
                    
                    Text("Connected")
                        .font(.caption)
                    
                    Button("Sign Out") {
                        authManager.logout()
                    }
                    .buttonStyle(LinkButtonStyle())
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

// MARK: - Sidebar Item

struct ZoneSidebarItem: View {
    let zone: GristZone
    let action: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // Status indicator
            Circle()
                .fill(statusColor(for: zone.status))
                .frame(width: 8, height: 8)
            
            // Zone info
            VStack(alignment: .leading, spacing: 4) {
                Text(zone.zoneName)
                    .font(.system(size: 12, weight: .medium, design: .default))
                    .lineLimit(1)
                
                Text(zone.zoneId)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Plan badge
            Text(zone.plan)
                .font(.system(size: 9))
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(planColor(for: zone.plan).opacity(0.2))
                .foregroundColor(planColor(for: zone.plan))
                .cornerRadius(4)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
        .cornerRadius(6)
        .onTapGesture {
            action()
        }
    }
    
    private func statusColor(for status: ZoneStatus) -> Color {
        switch status {
        case .active: return .green
        case .pending: return .orange
        case .deleted, .deactivated: return .red
        case .moved: return .purple
        }
    }
    
    private func planColor(for plan: String) -> Color {
        switch plan.lowercased() {
        case "free": return .green
        case "pro": return .blue
        case "business": return .purple
        case "enterprise": return .red
        default: return .gray
        }
    }
}

// MARK: - Welcome View for macOS

struct WelcomeView: View {
    @EnvironmentObject var zoneViewModel: ZoneViewModel
    
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "cloud.fill")
                .font(.system(size: 64))
                .foregroundColor(.orange)
            
            VStack(spacing: 8) {
                Text("Welcome to Cloudflare Dashboard")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("Select a zone from the sidebar to get started")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            if zoneViewModel.isLoading {
                ProgressView()
                    .padding(.top, 16)
            }
            
            // Quick actions section
            VStack(spacing: 16) {
                HStack(spacing: 16) {
                    VStack(spacing: 8) {
                        Text("\(zoneViewModel.zones.count)")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("Zones")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(NSColor.windowBackgroundColor))
                    .cornerRadius(8)
                    
                    VStack(spacing: 8) {
                        Text("Active")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(.green)
                        
                        Text("\(zoneViewModel.zones.filter { $0.status == .active }.count)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(NSColor.windowBackgroundColor))
                    .cornerRadius(8)
                }
            }
            
            // Help section
            VStack(spacing: 12) {
                Text("Need Help?")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 8) {
                    helpItem("Search zones", "Use the search field above")
                    helpItem("Manage DNS", "Select a zone, then click DNS tab")
                    helpItem("View analytics", "Open the Analytics section")
                }
                .font(.callout)
            }
            .padding()
            .background(Color(NSColor.windowBackgroundColor))
            .cornerRadius(12)
        }
        .frame(maxWidth: 500)
        .padding()
    }
    
    private func helpItem(_ title: String, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(Color.blue)
                .frame(width: 6, height: 6)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                    .fontWeight(.semibold)
                
                Text(description)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct MacOSEmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 48))
                .foregroundColor(.gray.opacity(0.5))
            
            VStack(spacing: 8) {
                Text("Not Connected")
                    .font(.title3)
                    .fontWeight(.semibold)
                
                Text("Sign in with your Grist API key to start managing Cloudflare zones")
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

