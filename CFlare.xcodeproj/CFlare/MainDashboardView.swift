//
//  MainDashboardView.swift
//  CFlare
//
//  Main macOS dashboard with Grist integration
//

import SwiftUI
import SwiftData

struct MainDashboardView: View {
    @EnvironmentObject var zoneViewModel: ZoneViewModel
    @State private var showingAddZone = false
    @State private var sidebarCollapsed = false
    @State private var selectedSidebarItem: SidebarItem = .zones
    
    enum SidebarItem: String, CaseIterable {
        case zones = "Zones"
        case analytics = "Analytics"
        case settings = "Settings"
        
        var systemImage: String {
            switch self {
            case .zones: return "globe"
            case .analytics: return "chart.line.uptrend.xyaxis"
            case .settings: return "gear"
            }
        }
    }
    
    var body: some View {
        NavigationView {
            HStack(spacing: 0) {
                // Sidebar - collapsible for macOS
                if !sidebarCollapsed {
                    MacOSSidebarView()
                        .frame(width: 280)
                        .frame(maxHeight: .infinity)
                        .background(Color(NSColor.controlBackgroundColor))
                }
                
                // Main Content Area
                VStack(spacing: 0) {
                    // Toolbar for macOS
                    MacOSToolbarView()
                        .background(Color(NSColor.windowBackgroundColor))
                        .overlay(Divider(), alignment: .bottom)
                    
                    // Content based on selection
                    switch selectedSidebarItem {
                    case .zones:
                        MacOSZonesView()
                    case .analytics:
                        MacOSAnalyticsView()
                    case .settings:
                        MacOSSettingsView()
                    }
                }
            }
        }
        .frame(minWidth: 1000, minHeight: 700)
        .navigationTitle("CFlare - Cloudflare Dashboard")
        .sheet(isPresented: $showingAddZone) {
            AddZoneView()
        }
        .onAppear {
            loadInitialData()
        }
    }
    
    private func loadInitialData() {
        // This would load zones from Grist API
        print("Loading initial dashboard data...")
    }
}

// MARK: - macOS Sidebar

struct MacOSSidebarView: View {
    @State private var selectedItem: SidebarItem = .zones
    @State private var selectedFilter: String = "all"
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "cloud.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.orange)
                    
                    Spacer()
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    Text("CFlare")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text("Cloudflare Dashboard")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            // Navigation
            VStack(alignment: .leading, spacing: 2) {
                ForEach(SidebarItem.allCases, id: \.self) { item in
                    SidebarButton(item: item)
                }
            }
            .padding(.vertical, 8)
            
            Spacer()
            
            // Footer with stats
            VStack(spacing: 8) {
                Divider()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("5 Active Zones")
                        .font(.caption)
                    
                    Text("Last updated: 2m ago")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
            }
            .padding(.top, 8)
        }
    }
}

// MARK: - Sidebar Button

struct SidebarButton: View {
    @EnvironmentObject var zoneViewModel: ZoneViewModel
    let item: SidebarItem
    
    var body: some View {
        Button(action: {
            // Navigation logic would go here
            print("Selected: \(item.rawValue)")
        }) {
            HStack(spacing: 12) {
                Image(systemName: item.systemImage)
                    .frame(width: 20)
                
                Text(item.rawValue)
                    .font(.system(size: 13, weight: .medium, design: .default))
                
                Spacer()
                
                // Badge for zones count
                if item == .zones {
                    Text("\(zoneViewModel.zones.count)")
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.2))
                        .cornerRadius(4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.accentColor.opacity(0.1))
            .cornerRadius(6)
        }
        .buttonStyle(PlainButtonStyle())
        .foregroundColor(.primary)
    }
}

// MARK: - macOS Toolbar

struct MacOSToolbarView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var zoneViewModel: ZoneViewModel
    
    var body: some View {
        HStack(spacing: 16) {
            // Left section - Quick actions
            HStack(spacing: 8) {
                ToolbarButton("Add Zone", systemImage: "plus.circle.fill") {
                    // Add zone logic
                }
                
                ToolbarButton("Refresh", systemImage: "arrow.clockwise") {
                    zoneViewModel.loadZones()
                }
                .disabled(zoneViewModel.isLoading)
            }
            
            // Center - Search
            HStack(spacing: 8) {
                MacOSSearchField()
                
                Picker("Filter", selection: .constant("active")) {
                    Text("All Zones").tag("all")
                    Text("Active").tag("active")
                    Text("Paused").tag("paused")
                }
                .pickerStyle(RoundedCornerStyle())
                .controlSize(.small)
            }
            .frame(maxWidth: 400)
            
            // Right section - Connection status
            HStack(spacing: 8) {
                Circle()
                    .fill(authManager.isAuthenticated ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                
                Text(authManager.isAuthenticated ? "Connected" : "Disconnected")
                    .font(.caption)
                
                Button("Settings") {
                    authManager.showSettings = true
                }
                .buttonStyle(LinkButtonStyle())
                
                Button("Sign Out") {
                    authManager.logout()
                }
                .buttonStyle(LinkButtonStyle())
                .foregroundColor(.red)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

// MARK: - Toolbar Components

struct ToolbarButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .frame(width: 16)
                
                Text(title)
                    .font(.system(size: 12, weight: .medium))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.accentColor.opacity(0.1))
            .foregroundColor(.accentColor)
            .cornerRadius(6)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct MacOSSearchField: View {
    @State private var searchText = ""
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
                .frame(width: 16)
            
            TextField("Search zones...", text: $searchText)
                .textFieldStyle(PlainTextFieldStyle())
                .font(.system(size: 12))
            
            if !searchText.isEmpty {
                Button(action: {
                    searchText = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .frame(width: 16)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(6)
        .frame(minHeight: 24)
    }
}
