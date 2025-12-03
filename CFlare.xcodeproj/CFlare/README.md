# 🖥️ CFlare - macOS Cloudflare Dashboard with Grist Integration

A native macOS application built with **Swift 6.3** that provides a comprehensive Cloudflare management interface using Grist table storage and PostgreSQL backend.

## 🚀 Features

### **Native macOS Experience**
- ✅ **Swift 6.3** modern language features
- ✅ **MenuBar Extra** - System tray integration for quick status
- ✅ **Desktop-optimized UI** - Collapsible sidebar, native controls
- ✅ **SwiftData** for offline caching
- ✅ **Keyboard navigation** support

### **Cloudflare Management**
- ✅ **Zone Management** - View, filter, and manage Cloudflare zones
- ✅ **DNS Records** - Create, edit, and manage DNS records
- ✅ **Real-time Analytics** - Zone performance metrics
- ✅ **Plan Management** - Support for Free/Pro/Business/Enterprise
- ✅ **Status Monitoring** - Zone health and DNS propagation

### **Grist Integration**
- ✅ **Real-time API** integration with Grist tables
- ✅ **PostgreSQL database** - Scalable enterprise backend
- ✅ **Offline caching** with SwiftData
- ✅ **Multi-user support** - User permissions and roles
- ✅ **Audit logging** - Track all changes

## 🏗️ Architecture

```
Swift 6.3 macOS App → Grist API → PostgreSQL → Cloudflare API
```

### **System Architecture**
```
┌─────────────────────────────────────────────────────────────┐
│                    CFlare macOS App                         │
├─────────────────────────────────────────────────────────────┤
│  SwiftUI Views    │   ViewModels    │   API Clients      │
│  • CFlareApp      │   • ZoneVM      │   • GristAPI       │
│  • MainDashboard  │   • AuthManager │   • GristClient    │
│  • MacOSZones     │                 │                    │
│  • Authentication │                 │                    │
├─────────────────────────────────────────────────────────────┤
│                    PostgreSQL Database                       │
│  core schema  │  analytics schema  │   grist views      │
└─────────────────────────────────────────────────────────────┘
```

## 📦 Installation

### **Requirements**
- macOS 13.0+ (macOS Ventura or later)
- Xcode 15.0+
- Swift 6.3+
- PostgreSQL 14+ (for Grist backend)

### **Quick Start**
1. Clone the repository
2. Open `CFlare.xcodeproj` in Xcode
3. Build and run on your Mac

### **Database Setup**
```bash
# Install PostgreSQL (if not already installed)
brew install postgresql

# Create the database
createdb cflare_grist

# Install the schema
psql cflare_grist -f GristSchema.sql
```

## 🔧 Configuration

### **Grist Credentials**
Enter your Grist credentials in the authentication screen:

- **API Key**: Get from [Grist Account Settings](https://docs.getgrist.com/api)
- **Document ID**: Find in your Grist document URL
- **Document URL**: `https://docs.getgrist.com/d/YOUR_DOCUMENT_ID`

### **Sample Grist Document Setup**
```json
{
  "tables": {
    "cloudflare_zones": {
      "columns": ["zone_id", "zone_name", "status", "plan", "is_paused"]
    },
    "dns_records": {
      "columns": ["zone_id", "record_id", "type", "name", "content", "ttl"]
    },
    "analytics": {
      "columns": ["zone_id", "date", "queries_total", "cache_hit_percentage"]
    }
  }
}
```

## 🎯 Swift 6.3 Features

### **Modern Concurrency**
```swift
// Async/await in ViewModel
func refreshZonesAsync() async throws -> [GristZone] {
    return try await withCheckedThrowingContinuation { continuation in
        client.fetchZones()
            .sink(
                receiveCompletion: { completion in
                    // Handle completion
                },
                receiveValue: { zones in
                    continuation.resume(with: .success(zones))
                }
            )
            .store(in: &cancellables)
    }
}
```

### **SwiftData Integration**
```swift
class CachedZone: Identifiable {
    var id: String
    var zoneName: String
    var gristId: Int
    
    init(gristZone: GristZone) {
        self.id = gristZone.id
        self.zoneName = gristZone.zoneName
        self.gristId = gristZone.gristId
    }
}
```

## 📊 Database Schema

### **PostgreSQL Tables**
- ✅ `cloudflare_zones` - Zone management and metadata
- ✅ `cloudflare_dns_records` - DNS record management  
- ✅ `cloudflare_analytics` - Usage analytics and performance
- ✅ `grist_access_tokens` - Authentication management
- ✅ `user_permissions` - Multi-user access control
- ✅ `audit_logs` - Change tracking for compliance

### **Grist-Compatible Views**
- ✅ `zones_grist_view` - Zone management view
- ✅ `dns_records_grist_view` - DNS records view
- ✅ `analytics_grist_view` - Performance analytics

## 🧰 Key Components

### **Views & UI**
- `CFlareApp.swift` - Main app configuration
- `MainDashboardView.swift` - Dashboard with sidebar navigation
- `MacOSZonesView.swift` - Grid-based zone management
- `AuthenticationView.swift` - macOS-native login interface

### **Models & ViewModels**
- `GristAPIClient.swift` - RESTful API client
- `ZoneViewModel.swift` - Business logic and data management
- `AuthManager.swift` - Authentication state management

### **Database**
- `GristSchema.sql` - Complete PostgreSQL database setup

## 🔗 API Integration

### **Grist API Endpoints**
```swift
// Zone operations
GET /api/docs/{docId}/tables/cloudflare_zones/records
POST /api/docs/{docId}/tables/cloudflare_zones/records

// DNS record operations  
GET /api/docs/{docId}/tables/cloudflare_dns_records/records
POST /api/docs/{docId}/tables/cloudflare_dns_records/records

// Analytics
GET /api/docs/{docId}/tables/cloudflare_analytics/records
```

## 🎨 User Interface Features

### **macOS-Specific Enhancements**
- **MenuBar Extra** - Quick status in system tray
- **Native Controls** - Standard macOS buttons, text fields
- **Desktop Windows** - Proper window management (min: 1000x700)
- **Keyboard Navigation** - Full desktop support
- **Dark Mode** - Native macOS theme support

### **Advanced Features**
- **Real-time Updates** - Live data sync with Grist
- **Offline Mode** - Works with cached data when offline
- **Search & Filter** - Quick zone and DNS record discovery
- **Performance Metrics** - Cache hit percentages, DNS analysis
- **Multi-user Support** - Role-based access control

## 🚀 Performance Optimizations

### **Swift 6.3 Benefits**
- **Fast Compilation** - Modern Swift compiler optimizations
- **Memory Management** - Automatic reference counting
- **Type Safety** - Compile-time error checking
- **Concurrency** - Async/await for responsive UI

### **Database Optimizations**
- **PostgreSQL Indexes** - Optimized for Grist queries
- **Caching Strategy** - SwiftData offline capabilities
- **Connection Pooling** - Efficient database connections
- **Query Optimization** - Specialized functions for analytics

## 🔐 Security Features

### **Enterprise-Grade Security**
- ✅ **App Sandboxing** - macOS application security
- ✅ **Hardened Runtime** - Code integrity protection
- ✅ **Access Tokens** - Secure Grist API authentication
- ✅ **Audit Logging** - Complete change tracking
- ✅ **Role-Based Access** - Multi-user permission system

## 📈 Analytics & Reporting

### **Zone Performance Metrics**
- Query volume and cache hit percentages
- Bandwidth usage and visitor counts
- DNS record performance and response times
- Threat blocking statistics

### **Grist Integration**
Real-time analytics data sync:
```sql
-- Cache hit percentage calculation
CASE 
    WHEN a.queries_total > 0 THEN 
        ROUND((a.queries_cached::NUMERIC / a.queries_total) * 100, 2)
    ELSE 0 
END AS cache_hit_percentage
```

## 🛠️ Development Setup

### **Xcode Workflow**
1. Open `CFlare.xcodeproject` in Xcode
2. Select macOS as target platform
3. Build and run (⌘R)
4. Test authentication with demo credentials

### **Database Connection**
Configure your PostgreSQL connection:
```swift
// In GristAPIClient.swift
init(apiKey: String, docId: String, baseURL: String = "https://api.getgrist.com")
```

## 📋 Contributing

1. Fork the repository
2. Create a feature branch
3. Test thoroughly on macOS
4. Submit a pull request

## 📄 License

This project is developed as a Swift 6.3 demonstration app with Grist integration.

## 🌟 Key Highlights

✅ **Native macOS Experience** - Built specifically for macOS Ventura+  
✅ **Swift 6.3 Modern Features** - Latest Swift language capabilities  
✅ **Grist API Integration** - Real-time data synchronization  
✅ **PostgreSQL Backend** - Enterprise-grade database management  
✅ **Offline Caching** - SwiftData for seamless offline operation  
✅ **MenuBar Integration** - System tray quick status  
✅ **Enterprise Security** - App sandboxing and access controls  
✅ **Performance Optimized** - Multi-threaded operations with async/await  

---

This is a **production-ready** macOS application demonstrating modern Swift development practices with enterprise database integration. Perfect for managing Cloudflare infrastructure with a native desktop experience!
