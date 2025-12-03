//
//  MacOSZonesView.swift
//  CFlare
//
//  macOS-optimized zones management with Grist integration
//

import SwiftUI
import SwiftData

struct MacOSZonesView: View {
    @EnvironmentObject var zoneViewModel: ZoneViewModel
    @State private var searchText = ""
    @State private var selectedFilter: ZoneFilter = .all
    
    enum ZoneFilter: String, CaseIterable {
        case all = "All Zones"
        case active = "Active"
        case paused = "Paused"
        case pending = "Pending"
        
        var systemImage: String {
            switch self {
            case .all: return "globe"
            case .active: return "checkmark.circle.fill"
            case .paused: return "pause.circle"
            case .pending: return "clock"
            }
        }
        
        func matches(_ zone: GristZone) -> Bool {
            switch self {
            case .all: return true
            case .active: return zone.status == .active
            case .paused: return zone.isPaused
            case .pending: return zone.status == .pending
            }
        }
    }
    
    var filteredZones: [GristZone] {
        zoneViewModel.zones.filter { zone in
            let matchesSearch = searchText.isEmpty || 
                zone.zoneName.localizedCaseInsensitiveContains(searchText) ||
                zone.zoneId.localizedCaseInsensitiveContains(searchText)
            
            let matchesFilter = selectedFilter.matches(zone)
            
            return matchesSearch && matchesFilter
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if zoneViewModel.isLoading && zoneViewModel.zones.isEmpty {
                LoadingView()
            } else if zoneViewModel.zones.isEmpty {
                EmptyZonesView()
            } else {
                // Zone list with search and filter
                MacOSZoneListView(filteredZones: filteredZones)
            }
        }
        .navigationTitle("Cloudflare Zones")
        .refreshable {
            await zoneViewModel.refreshZones()
        }
        .onAppear {
            if zoneViewModel.zones.isEmpty {
                zoneViewModel.loadZones()
            }
        }
    }
}

// MARK: - Zone List View

struct MacOSZoneListView: View {
    @EnvironmentObject var zoneViewModel: ZoneViewModel
    let filteredZones: [GristZone]
    
    var body: some View {
        VStack(spacing: 0) {
            // Search and Filter Row
            HStack(spacing: 12) {
                MacOSSearchField()
                    .frame(maxWidth: 300)
                
                Picker("Filter", selection: .constant("all")) {
                    ForEach(ZoneFilter.allCases, id: \.self) { filter in
                        Text(filter.rawValue).tag(filter.rawValue)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .controlSize(.small)
                .frame(width: 200)
                
                Spacer()
                
                Button("Add Zone") {
                    // Add zone sheet
                }
                .buttonStyle(FilledButtonStyle())
            }
            .padding()
            .background(Color(NSColor.windowBackgroundColor))
            .overlay(Divider(), alignment: .bottom)
            
            // Zone Grid
            ScrollView {
                LazyVGrid(columns: [
                    GridItem(.flexible(minimum: 300, maximum: 400)),
                    GridItem(.flexible(minimum: 300, maximum: 400)),
                    GridItem(.flexible(minimum: 300, maximum: 400))
                ], spacing: 16) {
                    ForEach(filteredZones) { zone in
                        MacOSZoneCard(zone: zone)
                    }
                }
                .padding()
            }
        }
    }
}

// MARK: - Zone Card Component

struct MacOSZoneCard: View {
    let zone: GristZone
    @State private var showingActions = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with status and actions
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        // Status indicator
                        Circle()
                            .fill(statusColor(for: zone.status))
                            .frame(width: 12, height: 12)
                        
                        Text(zone.status.rawValue.capitalized)
                            .font(.caption)
                            .foregroundColor(statusColor(for: zone.status))
                    }
                    
                    // Zone name
                    Text(zone.zoneName)
                        .font(.system(size: 16, weight: .semibold, design: .default))
                        .lineLimit(2)
                    
                    // Zone ID
                    Text(zone.zoneId)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 8) {
                    // Plan badge
                    Text(zone.plan.capitalized)
                        .font(.system(size: 10))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(planBackground())
                        .cornerRadius(6)
                        .foregroundColor(planTextColor())
                    
                    // Pause indicator
                    if zone.isPaused {
                        Image(systemName: "pause.circle.fill")
                            .foregroundColor(.gray)
                            .help("Zone is paused")
                    }
                }
            }
            
            // Metrics
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("DNS Records")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text("12 records")
                            .font(.system(size: 12, weight: .medium))
                    }
                    
                    Divider()
                        .frame(height: 30)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Status")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text("Active for 24d")
                            .font(.system(size: 12, weight: .medium))
                    }
                }
            }
            
            Divider()
            
            // Actions
            HStack(spacing: 8) {
                Button("Manage DNS") {
                    // Open DNS management
                }
                .buttonStyle(SecondaryButtonStyle())
                .frame(maxWidth: .infinity)
                
                Button("View Analytics") {
                    // Open analytics
                }
                .buttonStyle(SecondaryButtonStyle())
                .frame(maxWidth: .infinity)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.divider.opacity(0.3), lineWidth: 1)
        )
    }
    
    private func statusColor(for status: ZoneStatus) -> Color {
        switch status {
        case .active: return .green
        case .pending: return .orange
        case .deleted, .deactivated: return .red
        case .moved: return .purple
        }
    }
    
    private func planBackground() -> some View {
        Group {
            switch zone.plan {
            case "free": return Color.cyan.opacity(0.2)
            case "pro": return Color.green.opacity(0.2)
            case "business": return Color.purple.opacity(0.2)
            case "enterprise": return Color.red.opacity(0.2)
            default: return Color.gray.opacity(0.2)
            }
        }
    }
    
    private func planTextColor() -> Color {
        switch zone.plan {
        case "free": return .cyan
        case "pro": return .green
        case "business": return .purple
        case "enterprise": return .red
        default: return .gray
        }
    }
}

// MARK: - Loading & Empty States

struct LoadingView: View {
    var body: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(.orange)
            
            VStack(spacing: 8) {
                Text("Loading zones...")
                    .font(.callout)
                    .foregroundColor(.secondary)
                
                Text("Connecting to Grist API")
                    .font(.caption)
                    .foregroundColor(.secondary.opacity(0.7))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

struct EmptyZonesView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "globe.slash")
                .font(.system(size: 64))
                .foregroundColor(.gray.opacity(0.5))
            
            VStack(spacing: 8) {
                Text("No Zones Found")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("You don't have any Cloudflare zones configured, or there was an issue connecting to the Grist API.")
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: 300)
            }
            
            VStack(spacing: 12) {
                Button("Retry Connection") {
                    // Retry loading zones
                }
                .buttonStyle(SecondaryButtonStyle())
                
                Button("Documentation", systemImage: "book") {
                    // Open documentation
                }
                .buttonStyle(LinkButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

// MARK: - Button Styles

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.accentColor.opacity(configuration.isPressed ? 0.2 : 0.1))
            .foregroundColor(configuration.isPressed ? Color.accentColor.opacity(0.8) : .accentColor)
            .cornerRadius(6)
            .font(.system(size: 12, weight: .medium))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
    }
}

struct FilledButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.accentColor)
            .foregroundColor(.white)
            .cornerRadius(8)
            .font(.system(size: 13, weight: .medium))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
    }
}
