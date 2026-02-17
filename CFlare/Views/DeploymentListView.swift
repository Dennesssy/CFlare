//
//  DeploymentListView.swift
//  CFlare
//

import SwiftUI

struct DeploymentListView: View {
    @ObservedObject var api: CloudflareAPI
    var worker: Worker?
    @Binding var selectedDeployment: Deployment?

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
                            ForEach(mockDeployments(for: worker), id: \.id) { deployment in
                                DeploymentRow(deployment: deployment)
                                    .tag(deployment)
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
            selectedDeployment = nil
            if let newWorker = worker {
                Task {
                    await api.getWorkerAnalytics()
                }
            }
        }
    }
    
    private func mockDeployments(for worker: Worker) -> [Deployment] {
        [
            Deployment(
                id: "1",
                name: "\(worker.name)-deploy-1",
                url: "\(worker.name).workers.dev",
                created: Date().timeIntervalSince1970 * 1000 - 300000,
                state: "READY",
                creator: Deployment.Creator(username: "denn"),
                meta: Deployment.Meta(githubCommitAuthorName: "denn", githubCommitRef: "main", githubCommitMessage: "Update worker logic")
            ),
            Deployment(
                id: "2",
                name: "\(worker.name)-deploy-2",
                url: "\(worker.name)-staging.workers.dev",
                created: Date().timeIntervalSince1970 * 1000 - 86400000,
                state: "BUILDING",
                creator: Deployment.Creator(username: "denn"),
                meta: Deployment.Meta(githubCommitAuthorName: "denn", githubCommitRef: "feature-branch", githubCommitMessage: "Add new endpoint")
            )
        ]
    }
}

struct DeploymentRow: View {
    let deployment: Deployment

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Image(systemName: stateIcon(for: deployment.state))
                    .foregroundColor(stateColor(for: deployment.state))
                    .font(.title3)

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

    private func stateIcon(for state: String) -> String {
        switch state.uppercased() {
        case "READY": return "checkmark.circle.fill"
        case "BUILDING": return "arrow.triangle.2.circlepath.circle.fill"
        case "ERROR": return "xmark.circle.fill"
        case "QUEUED": return "hourglass.circle.fill"
        default: return "questionmark.circle.fill"
        }
    }

    private func stateColor(for state: String) -> Color {
        switch state.uppercased() {
        case "READY": return .green
        case "BUILDING": return .blue
        case "ERROR": return .red
        case "QUEUED": return .orange
        default: return .gray
        }
    }
}
