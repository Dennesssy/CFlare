//
//  DeploymentListView.swift
//  CFlare
//

import SwiftUI

struct DeploymentListView: View {
    @ObservedObject var api: CloudflareAPI
    var worker: Worker?
    @Binding var selectedDeployment: Deployment?
    @State private var deployments: [Deployment] = []
    @State private var isLoadingDeployments: Bool = false
    @State private var searchText: String = ""
    @State private var filterState: DeploymentStateFilter = .all
    
    enum DeploymentStateFilter: String, CaseIterable {
        case all = "All"
        case ready = "Ready"
        case building = "Building"
        case error = "Error"
        case queued = "Queued"
    }

    var filteredDeployments: [Deployment] {
        deployments.filter { deployment in
            // Filter by search text
            let matchesSearch = searchText.isEmpty || 
                deployment.name.localizedCaseInsensitiveContains(searchText) ||
                deployment.meta?.githubCommitMessage?.localizedCaseInsensitiveContains(searchText) ?? false
            
            // Filter by state
            let matchesState: Bool
            switch filterState {
            case .all:
                matchesState = true
            case .ready:
                matchesState = deployment.state.uppercased() == "READY"
            case .building:
                matchesState = deployment.state.uppercased() == "BUILDING"
            case .error:
                matchesState = deployment.state.uppercased() == "ERROR"
            case .queued:
                matchesState = deployment.state.uppercased() == "QUEUED"
            }
            
            return matchesSearch && matchesState
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if let worker = worker {
                // Analytics Dashboard - 4 charts stacked vertically
                ScrollView {
                    VStack(spacing: 12) {
                        // Workers Analytics
                        if !api.workerMetrics.isEmpty {
                            ProjectMetricsView(
                                title: "Workers Analytics",
                                metrics: api.workerMetrics.map { ProjectMetricsView.MetricItem(name: $0.name, value: $0.value, color: $0.color) }
                            )
                            .transition(.opacity)
                        }

                        // Web Analytics
                        if !api.webMetrics.isEmpty {
                            ProjectMetricsView(
                                title: "Web Analytics",
                                metrics: api.webMetrics.map { ProjectMetricsView.MetricItem(name: $0.name, value: $0.value, color: $0.color) }
                            )
                            .transition(.opacity)
                        }

                        // R2 Storage Analytics
                        if !api.r2Metrics.isEmpty {
                            ProjectMetricsView(
                                title: "R2 Storage Analytics",
                                metrics: api.r2Metrics.map { ProjectMetricsView.MetricItem(name: $0.name, value: $0.value, color: $0.color) }
                            )
                            .transition(.opacity)
                        }

                        // D1 Database Analytics
                        if !api.d1Metrics.isEmpty {
                            ProjectMetricsView(
                                title: "D1 Database Analytics",
                                metrics: api.d1Metrics.map { ProjectMetricsView.MetricItem(name: $0.name, value: $0.value, color: $0.color) }
                            )
                            .transition(.opacity)
                        }
                    }
                    .padding(.vertical, 8)
                }
                .frame(maxWidth: .infinity)

                Divider()

                // Deployments list
                if let error = api.analyticsErrorMessage, !error.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 36))
                            .foregroundColor(.secondary)

                        Text(error)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)

                        Button("Retry") {
                            Task {
                                await api.getWorkerAnalytics()
                                if let worker = worker {
                                    await loadDeployments(for: worker)
                                }
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                    .padding()
                } else if api.isLoadingAnalytics && api.workerMetrics.isEmpty {
                    ProgressView("Loading Analytics...")
                        .frame(maxHeight: .infinity)
                } else {
                    List {
                        Section("Recent Deployments") {
                            ForEach(filteredDeployments, id: \.id) { deployment in
                                DeploymentRow(deployment: deployment)
                                    .tag(deployment)
                                    .onTapGesture {
                                        selectedDeployment = deployment
                                    }
                            }
                        }
                    }
                    .searchable(text: $searchText, placement: .toolbar) {
                        Text("Search deployments...")
                    }
                    .toolbar {
                        ToolbarItem {
                            Menu {
                                Picker("Filter by state", selection: $filterState) {
                                    ForEach(DeploymentStateFilter.allCases, id: \.rawValue) { filter in
                                        Text(filter.rawValue).tag(filter)
                                    }
                                }
                                .pickerStyle(.menu)
                            } label: {
                                Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
                            }
                        }
                    }
                }
            } else {
                VStack {
                    Image(systemName: "folder")
                        .font(.system(size: 50))
                        .foregroundColor(.secondary)
                    Text("Select a Worker to view its analytics")
                        .font(.title)
                }
                .frame(maxHeight: .infinity)
            }
        }
        .navigationTitle(worker?.name ?? "Analytics")
        .onChange(of: worker) { _ in
            api.workerMetrics = []
            api.webMetrics = []
            api.r2Metrics = []
            api.d1Metrics = []
            deployments = []
            selectedDeployment = nil
            if let newWorker = worker {
                Task {
                    await api.getWorkerAnalytics()
                    await loadDeployments(for: newWorker)
                }
            }
        }
    }
    
    private func loadDeployments(for worker: Worker) async {
        isLoadingDeployments = true
        if let fetchedDeployments = await api.getDeployments(for: worker.name) {
            deployments = fetchedDeployments
        }
        isLoadingDeployments = false
    }
}

struct DeploymentRow: View {
    let deployment: Deployment

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                StatusBadge(deployment.state, showText: false)

                VStack(alignment: .leading, spacing: 2) {
                    Text(deployment.meta?.githubCommitMessage ?? "Manual Deployment")
                        .font(.headline)
                        .lineLimit(1)

                    Text("by **\(deployment.creator.username)** on \(deployment.meta?.githubCommitRef ?? "branch")")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Text(Date(timeIntervalSince1970: deployment.created / 1000), style: .relative)
                    .font(.caption2)
                    .foregroundColor(.gray)
            }

            HStack {
                Text("https://\(deployment.url)")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.accentColor)
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.accentColor.opacity(0.1))
                    .cornerRadius(4)

                Button(action: {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString("https://\(deployment.url)", forType: .string)
                }) {
                    Image(systemName: "doc.on.doc")
                        .font(.caption2)
                }
                .buttonStyle(.plain)
                .help("Copy URL")
            }
            .padding(.leading, 32)
        }
        .padding(.vertical, 6)
    }

}
