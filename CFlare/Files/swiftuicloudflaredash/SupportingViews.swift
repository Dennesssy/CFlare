//
//  SupportingViews.swift
//  CloudflareDashboard
//
//  supporting views for the SwiftUI Cloudflare Dashboard
//

import SwiftUI

struct ZoneDetailView: View {
    let zoneId: String
    @EnvironmentObject var viewModel: ZoneViewModel
    @State private var selectedTab = 0
    @State private var showingEditZone = false
    
    var zone: GristZone? {
        viewModel.zones.first { $0.id == zoneId }
    }
    
    var body: some View {
        ScrollView {
            if let zone = zone {
                VStack(alignment: .leading, spacing: 20) {
                    // Zone header
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(zone.zoneName)
                                .font(.largeTitle)
                                .fontWeight(.bold)
                            
                            Spacer()
                            
                            if zone.isPaused {
                                Label("Paused", systemImage: "pause.circle.fill")
                                    .foregroundColor(.gray)
                                    .font(.callout)
                            }
                        }
                        
                        HStack {
                            Text("Zone ID: \(zone.id)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            StatusBadge(status: zone.status)
                                .help("Zone status: \(zone.status.rawValue)")
                        }
                    }
                    
                    // Zone info cards
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        InfoCard(
                            title: "Plan",
                            value: zone.plan.capitalized,
                            icon: planIcon(for: zone.plan),
                            color: planColor(for: zone.plan)
                        )
                        
                        InfoCard(
                            title: "Name Servers",
                            value: "\(zone.nameServers.count) servers",
                            icon: "server.rack",
                            color: .blue
                        )
                        
                        InfoCard(
                            title: "Step",
                            value: "\(zone.meta.step)",
                            icon: "arrow.right.circle",
                            color: .orange
                        )
                    }
                    
                    // Actions
                    HStack(spacing: 12) {
                        Button(action: { showingEditZone = true }) {
                            Label("Edit Zone", systemImage: "square.and.pencil")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                        
                        Button(action: { togglePauseZone(zone) }) {
                            Label(zone.isPaused ? "Resume" : "Pause", systemImage: zone.isPaused ? "play.fill" : "pause.fill")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(zone.isPaused ? Color.green : Color.orange)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                    }
                    
                    Divider()
                    
                    // DNS Records section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("DNS Records")
                                .font(.title2)
                                .fontWeight(.semibold)
                            
                            Spacer()
                            
                            Button("Add Record") {
                                addDNSRecord()
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }
                        
                        if let zone = zone {
                            DNSRecordsList(zone: zone)
                        }
                    }
                }
                .padding()
            } else {
                // Zone not found
                VStack(spacing: 20) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 48))
                        .foregroundColor(.orange)
                    
                    VStack(spacing: 8) {
                        Text("Zone Not Found")
                            .font(.headline)
                        
                        Text("The zone you're looking for might have been deleted or moved.")
                            .font(.callout)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            }
        }
        .navigationTitle(zone?.zoneName ?? "Zone")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingEditZone) {
            EditZoneView(zone: zone!, onSave: { updatedZone in
                updateZone(updatedZone)
            })
        }
        .onAppear {
            if let zone = zone {
                viewModel.loadDNSRecords(for: zone)
            }
        }
    }
    
    private func togglePauseZone(_ zone: GristZone) {
        viewModel.pauseZone(zone)
    }
    
    private func updateZone(_ zone: GristZone) {
        // In real implementation, would call API to update
        print("Zone updated: \(zone.zoneName)")
    }
    
    private func addDNSRecord() {
        // Implementation for adding DNS record
        print("Add DNS record for zone: \(zone?.zoneName ?? "")")
    }
    
    private func planIcon(for plan: String) -> String {
        switch plan.lowercased() {
        case "free": return "dollar.circle"
        case "pro": return "star.circle"
        case "business": return "building.2.crop.circle"
        case "enterprise": return "briefcase.circle"
        default: return "questionmark.circle"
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

struct InfoCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(color)
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct DNSRecordsList: View {
    let zone: GristZone
    @EnvironmentObject var viewModel: ZoneViewModel
    
    var body: some View {
        VStack(spacing: 12) {
            ForEach(viewModel.dnsRecords) { record in
                DNSRecordRow(record: record, onToggleProxy: {
                    toggleProxy(for: record)
                })
            }
            
            if viewModel.dnsRecords.isEmpty {
                Text("No DNS records found")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(40)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
            }
        }
    }
    
    private func toggleProxy(for record: GristDNSRecord) {
        let updatedRecord = GristDNSRecord(
            id: record.id,
            gristId: record.gristId,
            zoneId: record.zoneId,
            recordId: record.recordId,
            type: record.type,
            name: record.name,
            content: record.content,
            ttl: record.ttl,
            proxiable: record.proxiable,
            proxied: !record.proxied,
            priority: record.priority,
            locked: record.locked,
            createdOn: record.createdOn,
            modifiedOn: Date()
        )
        
        viewModel.updateDNSRecord(updatedRecord)
    }
}

struct DNSRecordRow: View {
    let record: GristDNSRecord
    let onToggleProxy: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            // Record type indicator
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: record.type.iconName)
                    .font(.system(size: 18))
                    .foregroundColor(.blue)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(record.name)
                        .font(.headline)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if record.proxiable && record.proxied {
                        Image(systemName: "cloud.fill")
                            .foregroundColor(.orange)
                            .help("Proxied through Cloudflare")
                    }
                }
                
                HStack {
                    Text(record.content)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text("\(record.ttl == 1 ? "Auto" : String(record.ttl))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if record.proxiable {
                Toggle("Proxy", isOn: .init(
                    get: { record.proxied },
                    set: { _ in onToggleProxy() }
                ))
                .labelsHidden()
                .tint(.orange)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - Supporting Views

struct DNSManagementView: View {
    @EnvironmentObject var viewModel: ZoneViewModel
    @State private var selectedZone: GristZone?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if let zone = selectedZone ?? viewModel.zones.first {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Managing DNS for")
                            .font(.callout)
                            .foregroundColor(.secondary)
                        
                        Text(zone.zoneName)
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("\(viewModel.dnsRecords.count) records")
                            .font(.callout)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                    
                    DNSRecordsList(zone: zone)
                    
                    // Add record button
                    Button(action: { addRecord(to: zone) }) {
                        Label("Add DNS Record", systemImage: "plus.circle.fill")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    .padding(.top, 20)
                } else {
                    EmptyStateView(
                        icon: "network.slash",
                        title: "No zones found",
                        message: "Add a zone first to manage DNS records",
                        actionTitle: "Add Zone",
                        action: { /* Add zone */ }
                    )
                }
            }
            .padding()
            .navigationTitle("DNS Management")
        }
        .onAppear {
            if selectedZone == nil && let firstZone = viewModel.zones.first {
                selectedZone = firstZone
                viewModel.loadDNSRecords(for: firstZone)
            }
        }
    }
    
    private func addRecord(to zone: GristZone) {
        // Implementation for adding new DNS record
        print("Add DNS record to zone: \(zone.zoneName)")
    }
}

struct AnalyticsOverviewView: View {
    @State private var selectedPeriod = "7d"
    let periods = ["24h", "7d", "30d", "90d"]
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Analytics")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Your zone performance metrics")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    
                    // Period selector
                    Picker("Period", selection: $selectedPeriod) {
                        ForEach(periods, id: \.self) { period in
                            Text(period).tag(period)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    
                    // Stats cards
                    StatsGrid()
                    
                    // Charts section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Traffic Overview")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        ChartPlaceholder()
                    }
                    .padding(.top)
                    
                    // Top zones
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Top Performing Zones")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        TopZonesList()
                    }
                }
                .padding()
            }
            .navigationTitle("Analytics")
        }
    }
}

struct StatsGrid: View {
    var body: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: 16) {
            StatCard(title: "Total Queries", value: "1.2M", trend: "+12%", isPositive: true)
            StatCard(title: "Cached Queries", value: "840K", trend: "+8%", isPositive: true)
            StatCard(title: "Bandwidth", value: "2.4 TB", trend: "+15%", isPositive: true)
            StatCard(title: "Threats Blocked", value: "2,341", trend: "-5%", isPositive: true)
        }
        .padding(.top, 8)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let trend: String
    let isPositive: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            HStack {
                Image(systemName: isPositive ? "arrow.up.right.circle" : "arrow.down.right.circle")
                    .foregroundColor(isPositive ? .green : .red)
                
                Text(trend)
                    .font(.caption)
                    .foregroundColor(isPositive ? .green : .red)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct SettingsView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var showingLogoutAlert = false
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Text("Grist Document")
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Text(authManager.gristDocId ?? "Not connected")
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    
                    if let docUrl = URL(string: "https://docs.getgrist.com") {
                        Link("Open in Grist", destination: docUrl)
                    }
                }
                
                Section("Appearance") {
                    Toggle("Auto-refresh", isOn: .constant(true))
                    Toggle("Show analytics tips", isOn: .constant(true))
                }
                
                Section("Notifications") {
                    Toggle("Zone status changes", isOn: .constant(true))
                    Toggle("DNS record updates", isOn: .constant(true))
                    Toggle("Traffic alerts", isOn: .constant(false))
                }
                
                Section("Advanced") {
                    Toggle("Debug mode", isOn: .constant(false))
                    NavigationLink("Export Data") {
                        ExportDataView()
                    }
                    NavigationLink("App Info") {
                        AppInfoView()
                    }
                }
                
                Section {
                    Button(role: .destructive) {
                        showingLogoutAlert = true
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Settings")
            .alert("Sign Out", isPresented: $showingLogoutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    authManager.logout()
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
        }
    }
}

// MARK: - Utility Views

struct StatusBadge: View {
    let status: ZoneStatus
    
    var body: some View {
        Label(status.rawValue.capitalized, systemImage: statusIcon())
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(statusColor().opacity(0.2))
            .foregroundColor(statusColor())
            .cornerRadius(8)
    }
    
    func statusColor() -> Color {
        switch status {
        case .active: return .green
        case .pending: return .orange
        case .deleted, .deactivated: return .red
        case .moved: return .purple
        }
    }
    
    func statusIcon() -> String {
        switch status {
        case .active: return "checkmark.circle"
        case .pending: return "clock"
        case .deleted, .deactivated: return "xmark.circle"
        case .moved: return "arrow.right.circle"
        }
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.blue.opacity(0.1))
            .foregroundColor(.blue)
            .cornerRadius(8)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    let actionTitle: String
    let action: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundColor(.gray.opacity(0.5))
            
            VStack(spacing: 8) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(message)
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
            }
            
            Button(actionTitle, action: action)
                .buttonStyle(FilledButtonStyle())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Additional Settings Views

struct ExportDataView: View {
    @State private var isExporting = false
    @State private var exportFormat = "SQL"
    
    var body: some View {
        Form {
            Section("Export Options") {
                Picker("Format", selection: $exportFormat) {
                    Text("SQL (Grist)").tag("SQL")
                    Text("JSON (Swift)").tag("JSON")
                    Text("CSV").tag("CSV")
                }
                
                Button("Export \(exportFormat)") {
                    exportData()
                }
                .disabled(isExporting)
            }
            
            if isExporting {
                HStack {
                    ProgressView()
                    Text("Exporting...")
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("Export Data")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func exportData() {
        isExporting = true
        
        // Simulate export process
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isExporting = false
        }
    }
}

struct AppInfoView: View {
    var body: some View {
        Form {
            Section("Application") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Build Date")
                    Spacer()
                    Text(Date.now.formatted(date: .abbreviated, time: .omitted))
                        .foregroundColor(.secondary)
                }
            }
            
            Section("Support") {
                Link("Documentation", destination: URL(string: "https://docs.getgrist.com")!)
                Link("Report Issue", destination: URL(string: "mailto:support@getgrist.com")!)
            }
            
            Section {
                Button("Share Diagnostic Data") {
                    shareDiagnosticData()
                }
            }
        }
        .navigationTitle("Application Info")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func shareDiagnosticData() {
        // Implementation for sharing debug information
        print("Sharing diagnostic data...")
    }
}

// MARK: - Placeholder Views

struct ChartPlaceholder: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color(.systemGray6))
            .frame(height: 200)
            .overlay(
                VStack(spacing: 8) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.system(size: 32))
                        .foregroundColor(.gray.opacity(0.6))
                    
                    Text("Chart placeholder")
                        .font(.callout)
                        .foregroundColor(.gray)
                }
            )
    }
}

struct TopZonesList: View {
    var body: some View {
        VStack(spacing: 12) {
            ForEach(["example.com", "api.example.com", "www.example.com"], id: \.self) { zone in
                TopZoneRow(
                    name: zone,
                    queries: Int.random(in: 1000...10000),
                    growth: Double.random(in: -50...50)
                )
            }
        }
    }
}

struct TopZoneRow: View {
    let name: String
    let queries: Int
    let growth: Double
    
    var body: some View {
        HStack {
            Text(name)
                .font(.subheadline)
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(queries.formatted()) queries")
                    .font(.caption)
                
                HStack(spacing: 4) {
                    Image(systemName: growth >= 0 ? "arrow.up" : "arrow.down")
                        .font(.caption)
                        .foregroundColor(growth >= 0 ? .green : .red)
                    
                    Text("\(abs(growth), specifier: "%.1f")%")
                        .font(.caption)
                        .foregroundColor(growth >= 0 ? .green : .red)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct EditZoneView: View {
    let zone: GristZone
    let onSave: (GristZone) -> Void
    
    @State private var zoneName: String
    @State private var zonePlan = "free"
    
    init(zone: GristZone, onSave: @escaping (GristZone) -> Void) {
        self.zone = zone
        self.onSave = onSave
        self._zoneName = State(initialValue: zone.zoneName)
        self._zonePlan = State(initialValue: zone.plan)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Zone Information") {
                    TextField("Zone Name", text: $zoneName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    
                    Picker("Plan", selection: $zonePlan) {
                        Text("Free").tag("free")
                        Text("Pro").tag("pro")
                        Text("Business").tag("business")
                        Text("Enterprise").tag("enterprise")
                    }
                }
            }
            .navigationTitle("Edit Zone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        // Dismiss
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var updatedZone = zone
                        updatedZone = GristZone(
                            id: zone.id,
                            gristId: zone.gristId,
                            zoneName: zoneName,
                            zoneId: zone.zoneId,
                            status: zone.status,
                            plan: zonePlan,
                            nameServers: zone.nameServers,
                            isPaused: zone.isPaused,
                            createdOn: zone.createdOn,
                            updatedOn: Date(),
                            meta: zone.meta
                        )
                        onSave(updatedZone)
                    }
                }
            }
        }
    }
}
