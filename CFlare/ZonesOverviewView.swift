//
//  ZonesOverviewView.swift
//  CloudflareDashboard
//
//  SwiftUI Zones Overview with Grist integration
//

import SwiftUI
import SwiftData

struct ZonesOverviewView: View {
    @EnvironmentObject var viewModel: ZoneViewModel
    @State private var showingAddZone = false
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
    }
    
    var filteredZones: [GristZone] {
        viewModel.zones.filter { zone in
            // Filter by search text
            let matchesSearch = searchText.isEmpty || 
                zone.zoneName.localizedCaseInsensitiveContains(searchText) ||
                zone.zoneId.localizedCaseInsensitiveContains(searchText)
            
            // Filter by status
            let matchesFilter: Bool
            switch selectedFilter {
            case .all:
                matchesFilter = true
            case .active:
                matchesFilter = zone.status == .active
            case .paused:
                matchesFilter = zone.isPaused
            case .pending:
                matchesFilter = zone.status == .pending
            }
            
            return matchesSearch && matchesFilter
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header with stats
                SummaryHeader()
                
                // Search and Filter
                VStack(spacing: 12) {
                    // Search bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("Search zones", text: $searchText)
                            .textFieldStyle(PlainTextFieldStyle())
                    }
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                    
                    // Filter pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(ZoneFilter.allCases, id: \.self) { filter in
                                FilterPill(
                                    title: filter.rawValue,
                                    iconName: filter.systemImage,
                                    isSelected: filter == selectedFilter
                                ) {
                                    selectedFilter = filter
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal)
                
                if viewModel.isLoading && viewModel.zones.isEmpty {
                    LoadingView()
                } else if viewModel.zones.isEmpty {
                    EmptyZonesView()
                } else {
                    // Zone list
                    List {
                        ForEach(filteredZones) { zone in
                            ZoneRow(zone: zone)
                                .listRowInsets(EdgeInsets())
                                .padding(.horizontal)
                                .padding(.vertical, 8)
                        }
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Cloudflare Zones")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { showingAddZone = true }) {
                        Image(systemName: "plus")
                    }
                    .sheet(isPresented: $showingAddZone) {
                        AddZoneView()
                    }
                }
                
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Refresh") {
                        viewModel.loadZones()
                    }
                    .disabled(viewModel.isLoading)
                }
            }
        }
        .refreshable {
            await viewModel.refreshZones()
        }
        .onAppear {
            if viewModel.zones.isEmpty {
                viewModel.loadZones()
            }
        }
    }
}

// MARK: - Summary Header

struct SummaryHeader: View {
    @EnvironmentObject var viewModel: ZoneViewModel
    
    var body: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(viewModel.zones.count)")
                    .font(.system(.largeTitle, design: .rounded))
                    .fontWeight(.semibold)
                    .foregroundColor(.orange)
                
                Text("Total Zones")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("Last Updated")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if let lastUpdate = viewModel.lastUpdate {
                    Text(lastUpdate, style: .relative)
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.secondary)
                } else {
                    ProgressView()
                        .scaleEffect(0.8)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}

// MARK: - Zone Row

struct ZoneRow: View {
    let zone: GristZone
    
    var body: some View {
        NavigationLink(destination: ZoneDetailView(zoneId: zone.id)) {
            HStack(spacing: 16) {
                // Zone status indicator
                Circle()
                    .fill(statusColor(for: zone.status))
                    .frame(width: 12, height: 12)
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(zone.zoneName)
                            .font(.headline)
                            .lineLimit(1)
                        
                        if zone.isPaused {
                            Image(systemName: "pause.circle.fill")
                                .foregroundColor(.gray)
                                .help("Zone is paused")
                        }
                    }
                    
                    HStack {
                        Text("." + zone.zoneName)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text(zone.plan)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(planBackground())
                            .cornerRadius(8)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(Color(.systemGray2))
                    .font(.caption.weight(.semibold))
            }
            .contentShape(Rectangle())
            .padding(.vertical, 12)
        }
    }
    
    private func statusColor(for status: ZoneStatus) -> Color {
        switch status {
        case .active:
            return .green
        case .pending:
            return .orange
        case .deleted, .deactivated:
            return .red
        case .moved:
            return .purple
        }
    }
    
    private func planBackground() -> some View {
        Group {
            switch zone.plan {
            case "free":
                Color.cyan.opacity(0.2)
            case "pro":
                Color.green.opacity(0.2)
            case "business":
                Color.purple.opacity(0.2)
            case "enterprise":
                Color.red.opacity(0.2)
            default:
                Color.gray.opacity(0.2)
            }
        }
    }
}

// MARK: - Filter Pill

struct FilterPill: View {
    let title: String
    let iconName: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: iconName)
                    .font(.system(size: 14))
                
                Text(title)
                    .font(.system(size: 14, weight: .medium))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(isSelected ? Color.orange : Color(.systemGray6))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(20)
        }
    }
}

// MARK: - Loading State

struct LoadingView: View {
    var body: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(.orange)
            
            Text("Loading Cloudflare zones...")
                .font(.callout)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

// MARK: - Empty State

struct EmptyZonesView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "globe.slash")
                .font(.system(size: 64))
                .foregroundColor(.gray.opacity(0.5))
            
            Text("No zones found")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            Text("You don't have any Cloudflare zones configured. Add one to get started.")
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

// MARK: - Add Zone View

struct AddZoneView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var viewModel: ZoneViewModel
    
    @State private var zoneName = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Add New Zone")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Zone Name")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    TextField("example.com", text: $zoneName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .textContentType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                
                if let errorMessage = errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                        .font(.callout)
                }
                
                Spacer()
                
                HStack(spacing: 12) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Button("Add Zone") {
                        addZone()
                    }
                    .buttonStyle(FilledButtonStyle())
                    .disabled(zoneName.isEmpty || isLoading)
                }
            }
            .padding()
            .navigationTitle("Add Zone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func addZone() {
        isLoading = true
        errorMessage = nil
        
        viewModel.addZone(name: zoneName.trimmingCharacters(in: .whitespacesAndNewlines)) { result in
            DispatchQueue.main.async {
                isLoading = false
                
                switch result {
                case .success:
                    dismiss()
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}

// MARK: - Button Styles

struct FilledButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.orange)
            .foregroundColor(.white)
            .cornerRadius(10)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
