//
//  AuthenticationView.swift
//  CFlare
//
//  Grist API authentication with macOS-native UI
//

import SwiftUI

struct AuthenticationView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var apiKey = ""
    @State private var docId = ""
    @State private var isLoading = false
    @State private var showError = false
    @FocusState private var focusField: FocusField?
    
    enum FocusField {
        case apiKey, docId
    }
    
    var body: some View {
        VStack(spacing: 32) {
            // Header
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: 72))
                        .foregroundColor(.orange)
                    
                    Text("CFlare")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                
                VStack(spacing: 4) {
                    Text("Connect to Grist")
                        .font(.title)
                        .fontWeight(.semibold)
                    
                    Text("Enter your Grist API credentials to access Cloudflare data")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: 320)
                }
                
                VStack(spacing: 2) {
                    Text("Don't have Grist?")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("Get API Key from Grist") {
                        if let url = URL(string: "https://docs.getgrist.com/api") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(LinkButtonStyle())
                    .font(.caption)
                }
            }
            
            // Form
            VStack(spacing: 20) {
                // API Key field
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Grist API Key")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Button("Find API Key") {
                            if let url = URL(string: "https://docs.getgrist.com/api") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .font(.caption)
                    }
                    
                    FieldLabel(
                        "Your Grist API key for authentication",
                        systemImage: "key.fill"
                    )
                    
                    SecureField("Enter your Grist API key", text: $apiKey)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .textContentType(.none)
                        .font(.body)
                        .focused($focusField, equals: .apiKey)
                        .onSubmit {
                            focusField = .docId
                        }
                }
                
                // Document ID field
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Grist Document ID")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Button("Find Doc ID") {
                            if let url = URL(string: "https://docs.getgrist.com") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .font(.caption)
                    }
                    
                    FieldLabel(
                        "The Grist document containing your Cloudflare data",
                        systemImage: "doc.text"
                    )
                    
                    TextField("Enter Grist document ID", text: $docId)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .textContentType(.none)
                        .font(.body)
                        .focused($focusField, equals: .docId)
                        .onSubmit {
                            authenticate()
                        }
                }
                
                // Error state
                if showError {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                            .font(.caption)
                        
                        Text("Invalid Grist credentials")
                            .font(.caption)
                            .foregroundColor(.red)
                        
                        Spacer()
                    }
                    .padding(8)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(6)
                    .transition(.opacity)
                }
            }
            
            // Action Buttons
            VStack(spacing: 16) {
                Button(action: {
                    authenticate()
                }) {
                    HStack {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .controlSize(.small)
                                .scaleEffect(0.8)
                        }
                        
                        Text("Connect to Grist")
                            .fontWeight(.semibold)
                    }
                    .padding()
                    .frame(maxWidth: 280)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.accentColor.opacity(0.3), lineWidth: 1)
                    )
                }
                .disabled(apiKey.isEmpty || docId.isEmpty || isLoading)
                
                // Demo mode
                VStack(spacing: 4) {
                    Divider()
                        .frame(width: 60)
                    
                    Button("Try Demo Mode") {
                        tryDemoMode()
                    }
                    .buttonStyle(PlainButtonStyle())
                    .foregroundColor(.accentColor)
                    .font(.body)
                    .disabled(isLoading)
                }
            }
        }
        .frame(maxWidth: 400)
        .padding(40)
        .background(Color(NSColor.windowBackgroundColor))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.divider.opacity(0.2), lineWidth: 1)
        )
        .shadow(radius: 2)
    }
    
    // MARK: - Authentication Logic
    
    private func authenticate() {
        isLoading = true
        showError = false
        
        // For demo, immediate validation
        let isValid = authManager.login(apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines), docId: docId.trimmingCharacters(in: .whitespacesAndNewlines))
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            isLoading = false
            
            if !isValid {
                showError = true
            }
        }
    }
    
    private func tryDemoMode() {
        isLoading = true
        showError = false
        
        authManager.login(apiKey: "demo-grist-api-key", docId: "demo-grist-document-id")
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isLoading = false
        }
    }
}

// MARK: - Supporting Components

struct FieldLabel: View {
    let title: String
    let systemImage: String
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .foregroundColor(.secondary)
                .font(.caption)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
        }
    }
}

// MARK: - Additional Views

struct MacOSAnalyticsView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 64))
                .foregroundColor(.blue.opacity(0.6))
            
            VStack(spacing: 8) {
                Text("Analytics Coming Soon")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Zone performance metrics and traffic insights will be available here")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: 300)
            }
            
            HStack(spacing: 12) {
                Button("Documentation", systemImage: "book") {
                    // Open analytics docs
                }
                .buttonStyle(SecondaryButtonStyle())
                
                Button("Learn More", systemImage: "questionmark.circle") {
                    // Open learn more
                }
                .buttonStyle(LinkButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

struct MacOSSettingsView: View {
    @EnvironmentObject var authManager: AuthManager
    
    var body: some View {
        Form {
            Section("Grist Configuration") {
                HStack {
                    Text("Document ID")
                        .font(.callout)
                    
                    Spacer()
                    
                    Text(authManager.gristDocId ?? "Not connected")
                        .foregroundColor(.secondary)
                        .font(.callout)
                        .lineLimit(1)
                }
                
                if let docUrl = URL(string: "https://docs.getgrist.com/d/\(authManager.gristDocId ?? "")") {
                    Link("Open in Grist", destination: docUrl)
                }
            }
            
            Section("Appearance") {
                Toggle("Auto-refresh", isOn: .constant(true))
                Toggle("Show detailed analytics", isOn: .constant(false))
            }
            
            Section("Notifications") {
                Toggle("Zone status alerts", isOn: .constant(true))
                Toggle("DNS changes notifications", isOn: .constant(false))
            }
            
            Section("Data Management") {
                Button("Export Data") {
                    // Export functionality
                }
                .buttonStyle(SecondaryButtonStyle())
                
                Button("Refresh Cache") {
                    // Refresh cache
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            
            Section {
                Button(role: .destructive) {
                    authManager.logout()
                } label: {
                    HStack {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text("Sign Out")
                    }
                }
            }
        }
        .formStyle(GroupedFormStyle())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Button Styles

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.accentColor.opacity(0.1))
            .foregroundColor(.accentColor)
            .cornerRadius(8)
            .font(.body)
    }
}

struct LinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.accentColor)
            .font(.body)
            .padding(.vertical, 4)
    }
}
