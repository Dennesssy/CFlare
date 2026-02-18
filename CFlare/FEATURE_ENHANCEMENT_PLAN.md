# Feature Enhancement Plan

## Current State Analysis

### ✅ Already Implemented

1. **SwiftUI Charts** - ProjectMetricsView.swift uses Charts framework
   - Bar charts for metrics visualization
   - Color-coded metrics
   - Value formatting
   - Legend support

2. **WebView** - WebView.swift for deployment previews
   - WKWebView integration
   - URL loading
   - Navigation support

3. **Data Models** - Comprehensive models for:
   - Workers
   - Zones
   - Deployments
   - Analytics metrics (Worker, Web, R2, D1)

4. **API Client** - CloudflareAPI with:
   - Authentication
   - Error handling
   - Dependency injection
   - Async/await support

### 📊 Current Data Visualization Capabilities

**ProjectMetricsView supports:**
- Bar charts with Charts framework
- Multiple metric types (requests, errors, CPU, memory, etc.)
- Custom value formatting
- Color coding
- Legends
- Responsive layout

**DeploymentListView supports:**
- List of deployments
- State indicators (READY, BUILDING, ERROR, QUEUED)
- Creator information
- GitHub metadata
- Timestamp display
- URL copying

## Enhancement Plan

### 1. Enhanced Data Visualization

#### ✅ Already Available
- Bar charts for metrics
- Color-coded status indicators
- Copyable URLs

#### 🔧 To Implement

##### a. Interactive Charts
```swift
// Add to ProjectMetricsView
.onTapGesture { 
    // Show detailed view for selected metric
}

// Add drill-down view
struct MetricDetailView: View {
    let metric: MetricItem
    let timeRange: String
    // Show trend data, historical comparison, etc.
}
```

##### b. Time Series Charts
```swift
// Add to CloudflareAPI
func getWorkerMetricsTimeSeries(
    workerName: String,
    days: Int = 7
) async -> [TimeSeriesPoint]?

struct TimeSeriesPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}

// Add to ProjectMetricsView
LineMark(
    x: .value("Date", point.date),
    y: .value("Value", point.value)
)
```

##### c. Editable Fields
```swift
// Add to DeploymentRow
TextField("URL", text: .constant(deployment.url))
    .textFieldStyle(.roundedBorder)

// Or use a sheet for editing
.button {
    Text("Edit")
} action: {
    showEditSheet = true
}
.sheet(isPresented: $showEditSheet) {
    EditDeploymentView(deployment: deployment)
}
```

### 2. Pages Integration

#### 📄 Cloudflare Pages Support

**API Endpoints to Add:**
```swift
// Add to CloudflareAPI
func getPagesProjects() async -> [PagesProject]?
func getPagesProject(deploymentId: String) async -> PagesProject?
func getPagesDeployments(projectName: String) async -> [PagesDeployment]?
func deployPagesProject(projectName: String, branch: String) async -> PagesDeployment?

struct PagesProject: Codable, Identifiable {
    let id: String
    let name: String
    let productionBranch: String
    let latestDeployment: PagesDeployment?
    let subdomain: String?
    let createdAt: Date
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
}
```

**Views to Create:**
```swift
// PagesListView.swift
struct PagesListView: View {
    @ObservedObject var api: CloudflareAPI
    @State private var pagesProjects: [PagesProject] = []
    @State private var selectedProject: PagesProject?
    
    var body: some View {
        List(pagesProjects) { project in
            PagesProjectRow(project: project)
                .onTapGesture {
                    selectedProject = project
                }
        }
        .refreshable {
            await loadPagesProjects()
        }
    }
}

// PagesProjectRow.swift
struct PagesProjectRow: View {
    let project: PagesProject
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(project.name)
                    .font(.headline)
                Text("🌐 \(project.subdomain ?? "No domain")")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if let deployment = project.latestDeployment {
                StatusBadge(status: deployment.status)
            }
        }
    }
}

// PagesDeploymentView.swift
struct PagesDeploymentView: View {
    let deployment: PagesDeployment
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(deployment.projectName)
                    .font(.title)
                Spacer()
                StatusBadge(status: deployment.status)
            }
            
            Text(deployment.url)
                .font(.system(.body, design: .monospaced))
                .foregroundColor(.accentColor)
                .onTapGesture {
                    // Copy to clipboard
                }
            
            // Deployment metrics
            Chart(...) // Show build time, size, etc.
        }
    }
}
```

### 3. AI Integration

#### 🤖 Cloudflare AI Workers Support

**API Endpoints to Add:**
```swift
// Add to CloudflareAPI
func getAIModels() async -> [AIModel]?
func getAIModelUsage(modelName: String) async -> AIUsageStats?
func invokeAIModel(
    modelName: String,
    prompt: String,
    parameters: [String: Any]
) async -> AIResponse?

struct AIModel: Codable, Identifiable {
    let id: String
    let name: String
    let description: String?
    let provider: String
    let capabilities: [String]
}

struct AIUsageStats: Codable {
    let totalRequests: Int
    let totalTokens: Int
    let monthlyUsage: [MonthlyUsage]
}

struct AIResponse: Codable {
    let id: String
    let model: String
    let createdAt: Date
    let choices: [AIChoice]
    let usage: AIUsage
}
```

**Views to Create:**
```swift
// AIModelsView.swift
struct AIModelsView: View {
    @ObservedObject var api: CloudflareAPI
    @State private var models: [AIModel] = []
    @State private var selectedModel: AIModel?
    @State private var isInvoking: Bool = false
    @State private var prompt: String = ""
    @State private var response: AIResponse?
    
    var body: some View {
        VStack(spacing: 0) {
            List(models) { model in
                AIModelRow(model: model)
                    .onTapGesture {
                        selectedModel = model
                    }
            }
            
            Divider()
            
            if let model = selectedModel {
                AIPromptView(
                    model: model,
                    prompt: $prompt,
                    isInvoking: $isInvoking,
                    response: $response
                )
                .frame(height: 300)
            }
        }
    }
}

// AIPromptView.swift
struct AIPromptView: View {
    let model: AIModel
    @Binding var prompt: String
    @Binding var isInvoking: Bool
    @Binding var response: AIResponse?
    
    var body: some View {
        VStack(spacing: 12) {
            Text("Prompt for \(model.name)")
                .font(.headline)
            
            TextEditor(text: $prompt)
                .frame(minHeight: 100)
                .padding(4)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            
            Button(action: invokeAI) {
                if isInvoking {
                    ProgressView()
                } else {
                    Text("Invoke AI")
                }
            }
            .disabled(prompt.isEmpty || isInvoking)
            
            if let response = response {
                ResponseDisplay(response: response)
                    .frame(maxHeight: 200)
            }
        }
        .padding()
    }
    
    private func invokeAI() {
        isInvoking = true
        Task {
            response = await api.invokeAIModel(
                modelName: model.id,
                prompt: prompt,
                parameters: [:]
            )
            isInvoking = false
        }
    }
}

// ResponseDisplay.swift
struct ResponseDisplay: View {
    let response: AIResponse
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Response from \(response.model)")
                .font(.headline)
            
            ScrollView {
                Text(response.choices.first?.message.content ?? "No response")
                    .textSelection(.enabled)
            }
            
            HStack {
                Text("Tokens used: \(response.usage.totalTokens)")
                    .font(.caption)
                Spacer()
                Text("Model: \(response.model)")
                    .font(.caption)
            }
        }
    }
}
```

### 4. Unified Dashboard View

**Create a new view that integrates all services:**
```swift
// DashboardView.swift
struct DashboardView: View {
    @ObservedObject var api: CloudflareAPI
    @State private var selectedTab: DashboardTab = .workers
    
    enum DashboardTab {
        case workers
        case pages
        case ai
        case analytics
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Picker("Service", selection: $selectedTab) {
                Label("Workers", systemImage: "server.rack").tag(DashboardTab.workers)
                Label("Pages", systemImage: "doc.text.magnifyingglass").tag(DashboardTab.pages)
                Label("AI", systemImage: "brain.head.profile").tag(DashboardTab.ai)
                Label("Analytics", systemImage: "chart.bar").tag(DashboardTab.analytics)
            }
            .pickerStyle(.segmented)
            .padding()
            
            Divider()
            
            switch selectedTab {
            case .workers:
                WorkersDashboard(api: api)
            case .pages:
                PagesDashboard(api: api)
            case .ai:
                AIDashboard(api: api)
            case .analytics:
                AnalyticsDashboard(api: api)
            }
        }
    }
}

// WorkersDashboard.swift
struct WorkersDashboard: View {
    @ObservedObject var api: CloudflareAPI
    
    var body: some View {
        HStack(spacing: 0) {
            // Left panel - Workers list
            ProjectListView(api: api, selectedWorker: $selectedWorker)
                .frame(width: 250)
            
            Divider()
            
            // Right panel - Deployments & analytics
            DeploymentListView(api: api, worker: selectedWorker)
        }
    }
}
```

### 5. Enhanced Data Export

**Add copyable and exportable data:**
```swift
// Add to DeploymentRow
HStack {
    Text(deployment.url)
        .font(.system(.caption, design: .monospaced))
        .foregroundColor(.accentColor)
    
    Button(action: copyURL) {
        Image(systemName: "doc.on.doc")
    }
    .buttonStyle(.plain)
    .help("Copy URL")
}

// Add to ProjectMetricsView
Menu {
    Button("Copy as CSV") { copyAsCSV() }
    Button("Copy as JSON") { copyAsJSON() }
    Button("Export to File") { exportToFile() }
} label: {
    Image(systemName: "ellipsis.circle")
}

private func copyAsCSV() {
    let csv = metrics.map { "\($0.name),\($0.value)" }.joined(separator: "\n")
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(csv, forType: .string)
}
```

### 6. Advanced Filtering and Search

**Add search and filtering capabilities:**
```swift
// Add to DeploymentListView
.searchable(text: $searchText, placement: .toolbar) {
    Text("Search deployments...")
}

.filteredDeployments: [
    if !searchText.isEmpty {
        deployments.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    } else {
        deployments
    }
]

// Add to ProjectListView
.menu {
    Picker("Filter", selection: $filter) {
        Text("All").tag(Filter.all)
        Text("Recent").tag(Filter.recent)
        Text("Active").tag(Filter.active)
    }
    .pickerStyle(.menu)
}
```

## Implementation Priority

### Phase 1: Data Visualization Enhancements (1-2 days)
- [ ] Interactive charts with drill-down
- [ ] Time series charts
- [ ] Editable fields in deployment view
- [ ] Enhanced copy/export functionality
- [ ] Advanced filtering and search

### Phase 2: Pages Integration (2-3 days)
- [ ] Add Pages API endpoints
- [ ] Create Pages list view
- [ ] Create Pages deployment view
- [ ] Add Pages to dashboard
- [ ] Implement deployment triggers

### Phase 3: AI Integration (3-4 days)
- [ ] Add AI API endpoints
- [ ] Create AI models list
- [ ] Create AI prompt interface
- [ ] Add response display
- [ ] Implement usage tracking

### Phase 4: Unified Dashboard (1-2 days)
- [ ] Create tabbed dashboard
- [ ] Integrate all services
- [ ] Add cross-service analytics
- [ ] Implement navigation flow

## Technical Considerations

### Architecture
- Maintain existing `@MainActor` pattern
- Keep dependency injection (NetworkSession, TokenProvider)
- Use Combine for reactive updates
- Follow SwiftUI best practices

### Error Handling
- Consistent error messages
- User-friendly retry mechanisms
- Loading states for all async operations
- Empty states for no data

### Performance
- Pagination for large datasets
- Caching of API responses
- Debouncing for search inputs
- Efficient chart rendering

### Testing
- Unit tests for API methods
- UI tests for views
- Mock network responses
- Error scenario testing

## Migration Path

The implementation should be backward compatible:
- Existing Workers functionality remains unchanged
- New features are additive
- No breaking changes to existing APIs
- Gradual rollout of new views

## Documentation

- Update DEPLOYMENT_IMPLEMENTATION.md
- Add PAGES_INTEGRATION.md
- Add AI_INTEGRATION.md
- Add DASHBOARD_GUIDE.md
- Update README with new features
