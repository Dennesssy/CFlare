//
//  ContentView.swift
//  CFlare
//

import SwiftUI

struct ContentView: View {
    @StateObject private var api = CloudflareAPI()
    @State private var hasToken: Bool = KeychainHelper.read() != nil
    @State private var hasAccountId: Bool = KeychainHelper.readAccountId() != nil

    @State private var selectedWorker: Worker?
    @State private var selectedDeployment: Deployment?

    // UI State
    @State private var isPreviewCollapsed: Bool = false

    var body: some View {
        Group {
            if hasToken && hasAccountId {
                NavigationSplitView {
                    ProjectListView(api: api, selectedWorker: $selectedWorker)
                        .navigationSplitViewColumnWidth(min: 250, ideal: 280)
                } content: {
                    DeploymentListView(api: api, worker: selectedWorker, selectedDeployment: $selectedDeployment)
                        .navigationSplitViewColumnWidth(min: 500, ideal: 550)
                } detail: {
                    if !isPreviewCollapsed {
                        if let deployment = selectedDeployment {
                            WebView(url: URL(string: "https://\(deployment.url)"))
                                .ignoresSafeArea()
                        } else {
                            VStack(spacing: 20) {
                                Image(systemName: "globe")
                                    .font(.system(size: 60))
                                    .foregroundColor(.secondary)
                                Text("Select a deployment to preview")
                                    .font(.title2)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    } else {
                        VStack {
                            Text("Preview is hidden")
                                .font(.title3)
                                .foregroundColor(.secondary)
                            Button("Show Preview") {
                                withAnimation { isPreviewCollapsed = false }
                            }
                            .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button(action: {
                            withAnimation { isPreviewCollapsed.toggle() }
                        }) {
                            Label(isPreviewCollapsed ? "Show Preview" : "Hide Preview",
                                  systemImage: isPreviewCollapsed ? "sidebar.right" : "sidebar.right")
                        }
                        .help(isPreviewCollapsed ? "Show Web Preview" : "Hide Web Preview")
                    }

                    ToolbarItem {
                        Button(action: {
                            Task { await api.getWorkers() }
                        }) {
                            Image(systemName: "arrow.clockwise")
                        }
                        .help("Refresh Workers")
                    }

                    ToolbarItem {
                        Button(action: {
                            if let worker = selectedWorker {
                                Task {
                                    await api.getWorkerAnalytics()
                                    // In a real implementation, you'd call api.getDeployments here
                                    // and update the deployments list in DeploymentListView
                                }
                            }
                        }) {
                            Image(systemName: "arrow.clockwise")
                        }
                        .help("Refresh Deployments")
                    }

                    ToolbarItem {
                        Button(action: {
                            api.logout()
                            withAnimation { 
                                hasToken = false
                                hasAccountId = false
                            }
                        }) {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                        }
                        .help("Logout")
                    }
                }
            } else {
                APITokenView(hasToken: $hasToken, hasAccountId: $hasAccountId)
            }
        }
        .onAppear {
            hasToken = KeychainHelper.read() != nil
            hasAccountId = KeychainHelper.readAccountId() != nil
            if hasToken && hasAccountId {
                Task { await api.getWorkers() }
            }
        }
    }
}

// MARK: - API Token View
struct APITokenView: View {
    @Binding var hasToken: Bool
    @Binding var hasAccountId: Bool
    @State private var tokenInput: String = ""
    @State private var accountIdInput: String = ""
    @State private var errorMessage: String?
    @State private var showAuthSheet: Bool = false

    var body: some View {
        VStack(spacing: 25) {
            Image(systemName: "cloud.fill")
                .font(.system(size: 80))
                .foregroundColor(.primary)

            VStack(spacing: 8) {
                Text("CFlare")
                    .font(.system(size: 32, weight: .bold))

                Text("Cloudflare Workers Dashboard")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Button(action: { showAuthSheet = true }) {
                HStack {
                    Image(systemName: "safari.fill")
                    Text("Authorize via Cloudflare")
                }
                .frame(width: 280)
                .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Divider().frame(width: 300)

            VStack(alignment: .leading, spacing: 10) {
                Text("Or paste your credentials:")
                    .font(.caption)
                    .foregroundColor(.secondary)

                VStack(spacing: 12) {
                    SecureField("Cloudflare API Token", text: $tokenInput)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .frame(width: 300)

                    SecureField("Account ID", text: $accountIdInput)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .frame(width: 300)

                    Button("Save") {
                        saveCredentials()
                    }
                    .buttonStyle(.bordered)
                    .disabled(tokenInput.isEmpty || accountIdInput.isEmpty)
                }
            }

            if let errorMessage = errorMessage {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
        .sheet(isPresented: $showAuthSheet) {
            AuthLoginSheet(isPresented: $showAuthSheet, hasToken: $hasToken, hasAccountId: $hasAccountId)
        }
    }

    private func saveCredentials() {
        let tokenStatus = KeychainHelper.save(token: tokenInput)
        let accountStatus = KeychainHelper.saveAccountId(accountIdInput)
        
        if tokenStatus == errSecSuccess && accountStatus == errSecSuccess {
            withAnimation { 
                hasToken = true
                hasAccountId = true
            }
        } else {
            errorMessage = "Failed to save credentials to Keychain."
        }
    }
}

struct AuthLoginSheet: View {
    @Binding var isPresented: Bool
    @Binding var hasToken: Bool
    @Binding var hasAccountId: Bool
    @State private var tokenInput: String = ""
    @State private var accountIdInput: String = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Cloudflare Authentication").font(.headline)
                    Text("Create an API token and get your Account ID").font(.caption).foregroundColor(.secondary)
                }
                Spacer()
                Button("Done") { 
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(Color(NSColor.windowBackgroundColor))

            Divider()

            VStack(spacing: 20) {
                WebView(url: URL(string: "https://dash.cloudflare.com/profile/api-tokens"))
                    .frame(minWidth: 900, minHeight: 500)

                Divider()

                VStack(spacing: 12) {
                    Text("Paste your credentials below:")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    HStack(spacing: 12) {
                        SecureField("API Token", text: $tokenInput)
                            .textFieldStyle(RoundedBorderTextFieldStyle())

                        SecureField("Account ID", text: $accountIdInput)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                    .frame(width: 600)

                    Button("Save Credentials") {
                        let tokenStatus = KeychainHelper.save(token: tokenInput)
                        let accountStatus = KeychainHelper.saveAccountId(accountIdInput)
                        
                        if tokenStatus == errSecSuccess && accountStatus == errSecSuccess {
                            withAnimation {
                                hasToken = true
                                hasAccountId = true
                            }
                            isPresented = false
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(tokenInput.isEmpty || accountIdInput.isEmpty)
                }
                .padding()
            }
        }
    }
}
