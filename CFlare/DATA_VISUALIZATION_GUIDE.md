# Data Visualization & Feature Integration Guide

## ✅ Current Data Visualization Capabilities

### 1. SwiftUI Charts (Already Implemented)

**ProjectMetricsView.swift** provides comprehensive charting:

```swift
// Usage example:
ProjectMetricsView(
    title: "Workers Analytics",
    metrics: [
        ProjectMetricsView.MetricItem(
            name: "Requests",
            value: 5423.0,
            color: .blue
        ),
        ProjectMetricsView.MetricItem(
            name: "Errors",
            value: 123.0,
            color: .red
        )
    ]
)
```

**Features:**
- ✅ Bar charts using SwiftUI Charts framework
- ✅ Automatic value formatting (numbers, percentages, time)
- ✅ Color-coded metrics
- ✅ Legends with metric names
- ✅ Responsive layout
- ✅ Smooth animations

**Supported Metric Types:**
- Counts (Requests, Errors, Operations)
- Percentages (Cache Hit)
- Time (Load Time, CPU Time, Duration)
- Storage (Memory, Stored, Egress, Ingress)

---

### 2. Status Indicators (Newly Created)

**StatusBadge.swift** provides reusable status components:

```swift
// Basic usage:
StatusBadge("READY")

// Without text (icon only):
StatusBadge("BUILDING", showText: false)

// In a list:
ForEach(deployments) { deployment in
    HStack {
        StatusBadge(deployment.state)
        Text(deployment.name)
    }
}
```

**Supported Status Types:**
- ✅ READY (green)
- ✅ BUILDING (blue)
- ✅ ERROR (red)
- ✅ QUEUED (orange)
- ✅ PASSED (green)
- ✅ FAILED (red)
- ✅ RUNNING (green)
- ✅ STOPPED (red)
- ✅ Custom statuses (gray)

**Features:**
- ✅ Color-coded based on status
- ✅ Optional text display
- ✅ Consistent styling across app
- ✅ Preview provider for Xcode
- ✅ Reusable for Pages, AI, and other services

---

### 3. Data Tables & Lists

**DeploymentListView.swift** demonstrates:

```swift
// List with search and filtering:
List {
    ForEach(filteredDeployments) { deployment in
        DeploymentRow(deployment: deployment)
            .onTapGesture {
                selectedDeployment = deployment
            }
    }
}
.searchable(text: $searchText)
.toolbar {
    Menu {
        Picker("Filter", selection: $filter) {
            // Filter options
        }
    } label: {
        Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
    }
}
```

**Features:**
- ✅ Searchable lists
- ✅ State filtering
- ✅ Tap-to-select
- ✅ Row highlighting
- ✅ Metadata display

---

## 📝 Editable & Copyable Fields

### 1. Copyable Fields (Already Implemented)

**DeploymentRow.swift** includes URL copying:

```swift
// Current implementation:
HStack {
    Text("https://\(deployment.url)")
        .font(.system(.caption, design: .monospaced))
        .foregroundColor(.accentColor)
    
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
```

**Enhancement Options:**

```swift
// Add to any text field:
TextField("URL", text: .constant(deployment.url))
    .textFieldStyle(.roundedBorder)
    .onChange(of: deployment.url) { newValue in
        // Update URL
    }

// Add context menu:
Text(deployment.url)
    .contextMenu {
        Button("Copy") { copyToClipboard(deployment.url) }
        Button("Edit") { showEditSheet = true }
    }
```

---

### 2. Editable Fields (Pattern for Future)

**Example: Editable Deployment View**

```swift
struct EditDeploymentView: View {
    @Binding var deployment: Deployment
    @State private var isSaving: Bool = false
    @State private var errorMessage: String?
    
    var body: some View {
        Form {
            Section("Deployment Info") {
                TextField("Name", text: $deployment.name)
                TextField("URL", text: $deployment.url)
                
                Picker("State", selection: $deployment.state) {
                    ForEach(["READY", "BUILDING", "ERROR"], id: \.self) {
                        Text($0)
                    }
                }
            }
            
            Section("Metadata") {
                TextField("Commit Message", text: Binding(
                    get: { deployment.meta?.githubCommitMessage ?? "" },
                    set: { newValue in
                        if deployment.meta == nil {
                            deployment.meta = Deployment.Meta(
                                githubCommitAuthorName: nil,
                                githubCommitRef: nil,
                                githubCommitMessage: newValue
                            )
                        } else {
                            deployment.meta?.githubCommitMessage = newValue
                        }
                    }
                ))
            }
            
            Section {
                Button("Save") {
                    saveDeployment()
                }
                .disabled(isSaving)
                
                if isSaving {
                    ProgressView()
                }
            }
        }
        .formStyle(.grouped)
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "Unknown error")
        }
    }
    
    private func saveDeployment() {
        isSaving = true
        Task {
            let success = await api.updateDeployment(deployment)
            isSaving = false
            if !success {
                errorMessage = "Failed to save deployment"
            }
        }
    }
}
```

**Features to Add:**
- [ ] Text fields for editable properties
- [ ] Pickers for enum values
- [ ] Save/cancel buttons
- [ ] Loading indicators
- [ ] Error handling
- [ ] Validation

---

## 🔧 Reusable Structure for Pages & AI Integration

### Architecture Pattern

The app follows a consistent pattern that can be reused:

```
1. Data Model (Codable, Identifiable)
   └── PagesProject, PagesDeployment, AIModel, AIResponse

2. API Methods in CloudflareAPI
   └── getPagesProjects(), deployPagesProject(), invokeAIModel()

3. View Components
   └── PagesListView, PagesDeploymentView, AIModelsView, AIPromptView

4. Status Indicators
   └── StatusBadge (reusable for all services)

5. Charts & Metrics
   └── ProjectMetricsView (reusable for all analytics)
```

---

### Pages Integration Structure

#### 1. Data Models

```swift
// Add to CloudflareAPI.swift

struct PagesProject: Codable, Identifiable {
    let id: String
    let name: String
    let productionBranch: String
    let latestDeployment: PagesDeployment?
    let subdomain: String?
    let createdAt: Date
    
    var displayName: String { name }
    var status: String { latestDeployment?.status ?? "UNKNOWN" }
}

struct PagesDeployment: Codable, Identifiable {
    let id: String
    let projectName: String
    let url: String
    let createdAt: Date
    let shortDeployId: String
    let environment: String
    let status: String
    let commitHash: String
    let commitMessage: String?
    
    var displayDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: createdAt)
    }
}

struct PagesResponse: Codable {
    let result: [PagesProject]?
    let success: Bool
    let errors: [String]?
    let messages: [String]?
}
```

#### 2. API Methods

```swift
// Add to CloudflareAPI.swift

extension CloudflareAPI {
    // MARK: - Pages Methods

    func getPagesProjects() async -> [PagesProject]? {
        guard !isLoadingPages else { return nil }
        isLoadingPages = true
        pagesErrorMessage = nil
        
        do {
            guard let accountId = tokenProvider.accountId else {
                throw APIError.missingToken
            }
            
            let request = try createRequest(
                path: "/accounts/\(accountId)/pages/projects"
            )
            
            let (data, response) = try await session.data(for: request)
            try validateHTTPResponse(response, data: data)
            
            let decoder = makeDecoder()
            let decoded = try decoder.decode(PagesResponse.self, from: data)
            return decoded.result ?? []
        } catch {
            handleError(error)
            return nil
        }
    }

    func getPagesDeployments(projectName: String) async -> [PagesDeployment]? {
        // Similar implementation for deployments
    }

    func deployPagesProject(projectName: String, branch: String) async -> PagesDeployment? {
        // POST to trigger deployment
    }
}
```

#### 3. Views

```swift
// Create new file: Views/PagesListView.swift

struct PagesListView: View {
    @ObservedObject var api: CloudflareAPI
    @State private var projects: [PagesProject] = []
    @State private var isLoading: Bool = false
    @State private var searchText: String = ""
    
    var filteredProjects: [PagesProject] {
        if searchText.isEmpty {
            return projects
        }
        return projects.filter { project in
            project.name.localizedCaseInsensitiveContains(searchText) ||
            project.subdomain?.localizedCaseInsensitiveContains(searchText) ?? false
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            List {
                ForEach(filteredProjects) { project in
                    PagesProjectRow(project: project)
                        .onTapGesture {
                            // Navigate to project details
                        }
                }
            }
            .searchable(text: $searchText, placement: .toolbar)
            .toolbar {
                ToolbarItem {
                    Button("Refresh") {
                        loadProjects()
                    }
                }
            }
            
            if isLoading && projects.isEmpty {
                ProgressView("Loading Pages projects...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle("Pages")
        .onAppear {
            loadProjects()
        }
    }
    
    private func loadProjects() {
        isLoading = true
        if let fetchedProjects = await api.getPagesProjects() {
            projects = fetchedProjects
        }
        isLoading = false
    }
}

struct PagesProjectRow: View {
    let project: PagesProject
    
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(project.name)
                    .font(.headline)
                
                if let subdomain = project.subdomain {
                    Text("🌐 \(subdomain)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text("Branch: \(project.productionBranch)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            StatusBadge(project.status)
        }
        .padding(.vertical, 8)
    }
}
```

---

### AI Integration Structure

#### 1. Data Models

```swift
// Add to CloudflareAPI.swift

struct AIModel: Codable, Identifiable {
    let id: String
    let name: String
    let description: String?
    let provider: String
    let capabilities: [String]
    let inputSchema: AIInputSchema?
    
    var displayName: String { name }
    var shortDescription: String {
        description ?? "No description available"
    }
}

struct AIInputSchema: Codable {
    let type: String
    let properties: [String: AIProperty]?
}

struct AIProperty: Codable {
    let type: String
    let description: String?
    let required: Bool
}

struct AIResponse: Codable {
    let id: String
    let model: String
    let createdAt: Date
    let choices: [AIChoice]
    let usage: AIUsage
}

struct AIChoice: Codable {
    let message: AIMessage
    let finishReason: String?
}

struct AIMessage: Codable {
    let role: String
    let content: String
}

struct AIUsage: Codable {
    let promptTokens: Int
    let completionTokens: Int
    let totalTokens: Int
}

struct AIModelsResponse: Codable {
    let result: [AIModel]?
    let success: Bool
    let errors: [String]?
}
```

#### 2. API Methods

```swift
// Add to CloudflareAPI.swift

extension CloudflareAPI {
    // MARK: - AI Methods

    func getAIModels() async -> [AIModel]? {
        guard !isLoadingAI else { return nil }
        isLoadingAI = true
        aiErrorMessage = nil
        
        do {
            let request = try createRequest(
                path: "/client/v4/ai/models"
            )
            
            let (data, response) = try await session.data(for: request)
            try validateHTTPResponse(response, data: data)
            
            let decoder = makeDecoder()
            let decoded = try decoder.decode(AIModelsResponse.self, from: data)
            return decoded.result ?? []
        } catch {
            handleError(error)
            return nil
        }
    }

    func invokeAIModel(
        modelName: String,
        prompt: String,
        parameters: [String: Any] = [:]
    ) async -> AIResponse? {
        guard !isLoadingAI else { return nil }
        isLoadingAI = true
        aiErrorMessage = nil
        
        do {
            let request = try createRequest(
                path: "/client/v4/ai/run/\(modelName)"
            )
            request.httpMethod = "POST"
            
            let requestBody: [String: Any] = {
                var body: [String: Any] = [
                    "prompt": prompt,
                    "return_text": true
                ]
                for (key, value) in parameters {
                    body[key] = value
                }
                return body
            }()
            
            request.httpBody = try JSONSerialization.data(
                withJSONObject: requestBody
            )
            
            let (data, response) = try await session.data(for: request)
            try validateHTTPResponse(response, data: data)
            
            let decoder = makeDecoder()
            let decoded = try decoder.decode(AIResponse.self, from: data)
            return decoded
        } catch {
            handleError(error)
            return nil
        }
    }
}
```

#### 3. Views

```swift
// Create new file: Views/AIModelsView.swift

struct AIModelsView: View {
    @ObservedObject var api: CloudflareAPI
    @State private var models: [AIModel] = []
    @State private var selectedModel: AIModel?
    @State private var isLoading: Bool = false
    @State private var searchText: String = ""
    
    var filteredModels: [AIModel] {
        if searchText.isEmpty {
            return models
        }
        return models.filter { model in
            model.name.localizedCaseInsensitiveContains(searchText) ||
            model.description?.localizedCaseInsensitiveContains(searchText) ?? false
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            List(selection: $selectedModel) {
                ForEach(filteredModels) { model in
                    AIModelRow(model: model)
                        .tag(model)
                }
            }
            .searchable(text: $searchText, placement: .toolbar)
            .toolbar {
                ToolbarItem {
                    Button("Refresh") {
                        loadModels()
                    }
                }
            }
            
            Divider()
            
            if let model = selectedModel {
                AIPromptView(model: model)
                    .frame(minHeight: 300)
            } else {
                VStack {
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Select an AI model to get started")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle("AI Models")
        .onAppear {
            loadModels()
        }
    }
    
    private func loadModels() {
        isLoading = true
        if let fetchedModels = await api.getAIModels() {
            models = fetchedModels
        }
        isLoading = false
    }
}

struct AIModelRow: View {
    let model: AIModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.name)
                .font(.headline)
            
            if let description = model.description {
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            HStack {
                Text(model.provider)
                    .font(.caption2)
                    .foregroundColor(.gray)
                
                Spacer()
                
                Text("🔧 \(model.capabilities.count) capabilities")
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
        }
        .padding(.vertical, 8)
    }
}

struct AIPromptView: View {
    let model: AIModel
    @State private var prompt: String = ""
    @State private var response: AIResponse?
    @State private var isInvoking: Bool = false
    @State private var errorMessage: String?
    
    var body: some View {
        VStack(spacing: 12) {
            Form {
                Section("Prompt") {
                    TextEditor(text: $prompt)
                        .frame(minHeight: 100)
                        .font(.body)
                }
                
                Section {
                    Button("Invoke AI") {
                        invokeAI()
                    }
                    .disabled(prompt.isEmpty || isInvoking)
                    
                    if isInvoking {
                        ProgressView()
                    }
                }
                
                if let response = response {
                    Section("Response") {
                        ScrollView {
                            Text(response.choices.first?.message.content ?? "No response")
                                .textSelection(.enabled)
                                .padding(.vertical, 8)
                        }
                        
                        HStack {
                            Text("Tokens: \(response.usage.totalTokens)")
                            Spacer()
                            Text("Model: \(model.name)")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
        }
        .padding()
    }
    
    private func invokeAI() {
        isInvoking = true
        errorMessage = nil
        Task {
            response = await api.invokeAIModel(
                modelName: model.id,
                prompt: prompt
            )
            isInvoking = false
        }
    }
}
```

---

## 🎨 Design System

### Colors
- **Green** - Success, Ready, Running, Passed
- **Blue** - Building, Deploying, Info
- **Red** - Error, Failed, Stopped
- **Orange** - Queued, Warning
- **Gray** - Unknown, Inactive

### Typography
- **Headlines** - Section titles, project names
- **Body** - Main content, descriptions
- **Caption** - Metadata, timestamps
- **Monospaced** - URLs, code

### Spacing
- **Padding** - 8pt for cards, 12pt for sections
- **Spacing** - 6pt between elements, 12pt between sections
- **Corner Radius** - 8pt for cards, 12pt for badges

---

## 📊 Chart Types Available

### 1. Bar Charts (Implemented)
```swift
Chart(metrics) { metric in
    BarMark(
        x: .value("Metric", metric.name),
        y: .value("Value", metric.value)
    )
    .foregroundStyle(metric.color.gradient)
}
```

### 2. Line Charts (Available in Charts)
```swift
Chart(timeSeries) { point in
    LineMark(
        x: .value("Date", point.date),
        y: .value("Value", point.value)
    )
    .foregroundStyle(.blue)
}
```

### 3. Area Charts (Available in Charts)
```swift
Chart(timeSeries) { point in
    AreaMark(
        x: .value("Date", point.date),
        y: .value("Value", point.value)
    )
    .foregroundStyle(.blue.opacity(0.3))
}
```

### 4. Point Charts (Available in Charts)
```swift
Chart(points) { point in
    PointMark(
        x: .value("X", point.x),
        y: .value("Y", point.y)
    )
    .foregroundStyle(.red)
}
```

### 5. Mixed Charts
```swift
Chart {
    ForEach(metrics) { metric in
        BarMark(
            x: .value("Metric", metric.name),
            y: .value("Value", metric.value)
        )
        .foregroundStyle(metric.color)
    }
    
    ForEach(averages) { avg in
        RuleMark(
            x: .value("Average", avg.name),
            y: .value("Value", avg.value)
        )
        .foregroundStyle(.gray)
        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5]))
    }
}
```

---

## 🔄 Reusable Components Summary

### Components Ready for Reuse

1. **StatusBadge** - For any status indicator
   - Location: `Views/StatusBadge.swift`
   - Usage: `StatusBadge("READY")`

2. **ProjectMetricsView** - For charting metrics
   - Location: `Views/ProjectMetricsView.swift`
   - Usage: Pass array of `MetricItem`

3. **WebView** - For web content preview
   - Location: `Views/WebView.swift`
   - Usage: `WebView(url: URL(string: "https://example.com"))`

4. **DeploymentRow** - For list items with metadata
   - Location: `Views/DeploymentListView.swift`
   - Can be generalized for other resource types

5. **Search & Filter Pattern** - For list filtering
   - Location: `Views/DeploymentListView.swift`
   - Pattern: Use `@State` for search text and filter state

---

## ✅ Best Practices

### 1. Data Models
- Always conform to `Codable` and `Identifiable`
- Use `Date` for timestamps (handled by custom decoder)
- Provide computed properties for display formatting
- Use optional fields for optional API responses

### 2. API Methods
- Always check loading state first
- Use `guard let` for required parameters
- Wrap in `do-catch` with proper error handling
- Call `validateHTTPResponse` for status codes
- Use consistent error handling pattern

### 3. Views
- Use `@State` for local view state
- Use `@ObservedObject` for observable objects
- Use `@Binding` for parent-child communication
- Extract complex logic to private methods
- Provide preview providers

### 4. Error Handling
- Show user-friendly messages
- Provide retry options
- Clear errors on new requests
- Use `@Published` error properties

---

## 🚀 Getting Started with New Features

### To Add a New Cloudflare Service

1. **Create Data Models**
   - Define `Codable` structs in `CloudflareAPI.swift`
   - Include response wrappers (e.g., `ServiceResponse`)

2. **Add API Methods**
   - Follow existing pattern in `CloudflareAPI`
   - Use dependency injection (session, tokenProvider)
   - Implement proper error handling

3. **Create Views**
   - List view for browsing resources
   - Detail view for individual items
   - Reuse existing components where possible

4. **Add to Dashboard**
   - Integrate into unified dashboard
   - Add navigation from main view
   - Provide refresh capability

5. **Test Thoroughly**
   - Test with real API credentials
   - Test error scenarios
   - Test empty states
   - Test loading states

---

## 📚 Resources

### SwiftUI Charts Documentation
- [Apple Charts Framework](https://developer.apple.com/documentation/charts)
- [SwiftUI Tutorials](https://developer.apple.com/tutorials/swiftui)

### Cloudflare API Documentation
- [Workers API](https://developers.cloudflare.com/api/)
- [Pages API](https://developers.cloudflare.com/pages/platform/api)
- [AI Workers](https://developers.cloudflare.com/workers-ai/)

### Design Guidelines
- [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/)
- [SwiftUI Style Guide](https://swiftui-lab.com/style-guide/)
