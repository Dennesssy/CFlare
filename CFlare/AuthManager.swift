//
//  AuthManager.swift
//  CloudflareDashboard
//
//  Authentication manager for Grist API access
//

import Foundation
import Combine
import SwiftUI
// UIKit is *not* needed – we’ll use SwiftUI’s openURL instead.

class AuthManager: ObservableObject {
    @Published var isAuthenticated = false
    @Published var gristApiKey: String?
    @Published var gristDocId: String?
    @Published var showSettings: Bool = false
    
    @AppStorage("gristApiKey") private var storedApiKey: String = ""
    @AppStorage("gristDocId") private var storedDocId: String = ""
    @AppStorage("isAuthenticated") private var authenticatedStorage: Bool = false
    
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        self.isAuthenticated = authenticatedStorage
        self.gristApiKey = storedApiKey
        self.gristDocId = storedDocId
    }
    
    // MARK: - Login/Logout
    
    func login(apiKey: String, docId: String, userId: String = "demo") -> Bool {
        // Validate the Grist API key and document ID with a test call
        let testClient = GristAPIClient(apiKey: apiKey, docId: docId)
        
        // Test authentication by fetching zones
        testClient.fetchZones()
            .sink(
                receiveCompletion: { completion in
                    switch completion {
                    case .failure(_):
                        print("Authentication failed - invalid Grist credentials")
                        // No need to set a separate flag; isAuthenticated stays false
                    case .finished:
                        print("Authentication successful")
                        
                        // Store credentials
                        DispatchQueue.main.async {
                            self.gristApiKey = apiKey
                            self.gristDocId = docId
                            self.storedApiKey = apiKey
                            self.storedDocId = docId
                            self.isAuthenticated = true
                            self.authenticatedStorage = true
                        }
                    }
                },
                receiveValue: { zones in
                    print("Successfully fetched \(zones.count) zones during auth validation")
                }
            )
            .store(in: &cancellables)
        
        // Wait for the authentication check to complete
        // In a real app, you'd use Combine or async/await
        return isAuthenticated
    }
    
    func logout() {
        gristApiKey = nil
        gristDocId = nil
        storedApiKey = ""
        storedDocId = ""
        isAuthenticated = false
        authenticatedStorage = false
        
        print("User logged out")
    }
    
    // MARK: - Grist Configuration
    
    func getGristClient() -> GristAPIClient? {
        guard let apiKey = gristApiKey,
              let docId = gristDocId else {
            return nil
        }
        return GristAPIClient(apiKey: apiKey, docId: docId)
    }
    
    // MARK: - Validation
    
    private func validateGristEndpoint() -> AnyPublisher<Bool, Never> {
        guard let client = getGristClient() else {
            return Just(false).eraseToAnyPublisher()
        }
        
        return client.fetchZones()
            .map { $0.count >= 0 } // Always returns true, just testing connection
            .replaceError(with: false)
            .eraseToAnyPublisher()
    }
}

// MARK: - Login View

struct LoginView: View {
    @EnvironmentObject var authManager: AuthManager
    
    // New environment value for opening URLs on any platform
    @Environment(\.openURL) private var openURL
    
    @State private var apiKey = ""
    @State private var docId = ""
    @State private var isLoading = false
    @State private var showError = false
    @FocusState private var focusField: FocusField?
    
    enum FocusField {
        case apiKey, docId
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                // Welcome section
                VStack(spacing: 16) {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.orange)
                    
                    Text("Cloudflare Dashboard")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Powered by Grist")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
                .padding(.bottom, 30)
                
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
                                    openURL(url)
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
                                    openURL(url)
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
                        }
                        
                        Text("Connect to Grist")
                            .fontWeight(.semibold)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .disabled(apiKey.isEmpty || docId.isEmpty || isLoading)
            }
            .padding()
            // Hide the navigation bar only on platforms that support it (iOS, iPadOS, etc.)
            #if os(iOS) || os(tvOS) || os(watchOS)
            .navigationBarHidden(true)
            #endif
            .onSubmit {
                if focusField == .apiKey {
                    focusField = .docId
                } else {
                    login()
                }
            }
            
            Spacer()
        }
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

// MARK: - Quick Actions

struct QuickActionsView: View {
    @EnvironmentObject var authManager: AuthManager
    
    var body: some View {
        HStack(spacing: 20) {
            QuickActionButton(
                title: "Demo Mode",
                iconName: "play.circle.fill",
                color: .green
            ) {
                authenticateDemo()
            }
            
            QuickActionButton(
                title: "Clear All",
                iconName: "clear.fill",
                color: .red
            ) {
                authManager.logout()
            }
        }
        .padding()
    }
    
    private func authenticateDemo() {
        // Demo mode with sample data
        authManager.login(
            apiKey: "demo-api-key",
            docId: "demo-doc-id",
            userId: "demo@example.com"
        )
    }
}

struct QuickActionButton: View {
    let title: String
    let iconName: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: iconName)
                    .font(.system(size: 24))
                
                Text(title)
                    .font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(color.opacity(0.1))
            .cornerRadius(10)
        }
        .foregroundColor(color)
    }
}
