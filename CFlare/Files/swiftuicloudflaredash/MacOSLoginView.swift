//
//  MacOSLoginView.swift
//  CloudflareDashboard
//
//  macOS-optimized login interface for Swift 6.3
//

import SwiftUI

struct MacOSLoginView: View {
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
        VStack(spacing: 30) {
            // Welcome section
            VStack(spacing: 16) {
                Image(systemName: "cloud.fill")
                    .font(.system(size: 64))
                    .foregroundColor(.orange)
                
                Text("Cloudflare Dashboard")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("Native macOS app powered by Grist")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            
            VStack(spacing: 20) {
                // API Key field
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Grist API Key")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Button("Get API Key") {
                            if let url = URL(string: "https://docs.getgrist.com/api") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .font(.caption)
                    }
                    
                    SecureField("Enter your Grist API key", text: $apiKey)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .focused($focusField, equals: .apiKey)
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
                    
                    TextField("Grist document ID", text: $docId)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .focused($focusField, equals: .docId)
                }
            }
            
            // Error message
            if showError {
                Label("Invalid Grist credentials", systemImage: "exclamationmark.triangle.fill")
                    .foregroundColor(.red)
                    .font(.callout)
                    .transition(.opacity)
            }
            
            // Login button
            Button(action: {
                login()
            }) {
                HStack {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .controlSize(.small)
                    }
                    
                    Text("Connect to Grist")
                        .fontWeight(.semibold)
                }
                .padding()
                .frame(maxWidth: 200)
                .background(Color.orange)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
            .disabled(apiKey.isEmpty || docId.isEmpty || isLoading)
            
            // Demo button
            Button("Try Demo Mode") {
                authManager.login(apiKey: "demo-api-key", docId: "demo-doc-id")
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(isLoading)
        }
        .frame(maxWidth: 400)
        .padding()
    }
    
    private func login() {
        isLoading = true
        showError = false
        
        // For demo, using simple validation
        let success = authManager.login(apiKey: apiKey, docId: docId)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            isLoading = false
            
            if !success {
                showError = true
            }
        }
    }
}
