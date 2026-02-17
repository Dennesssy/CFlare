//
//  ProjectListView.swift
//  CFlare
//

import SwiftUI

struct ProjectListView: View {
    @ObservedObject var api: CloudflareAPI
    @Binding var selectedWorker: Worker?

    var body: some View {
        VStack {
            if api.isLoadingWorkers && api.workers.isEmpty {
                ProgressView("Loading Workers...")
            } else if let errorMessage = api.workersErrorMessage {
                VStack {
                    Text("Error")
                        .font(.headline)
                    Text(errorMessage)
                        .font(.caption)
                }
            } else {
                List(api.workers, selection: $selectedWorker) { worker in
                    HStack {
                        Image(systemName: "bolt.fill")
                            .font(.title2)
                            .frame(width: 30)
                        VStack(alignment: .leading) {
                            Text(worker.name).font(.headline)
                            if let createdAt = worker.createdAt {
                                Text("Created \(Date().timeIntervalSince(createdAt) / 86400, format: .number) days ago")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .tag(worker)
                }
                .listStyle(SidebarListStyle())
            }
        }
        .navigationTitle("Workers")
    }
}
