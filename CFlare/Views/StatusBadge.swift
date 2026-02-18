//
//  StatusBadge.swift
//  CFlare
//
//  Reusable status badge component for deployments, pages, and other resources
//

import SwiftUI

struct StatusBadge: View {
    let status: String
    let showText: Bool
    
    init(_ status: String, showText: Bool = true) {
        self.status = status
        self.showText = showText
    }
    
    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
            
            if showText {
                Text(statusText)
                    .font(.caption)
                    .fontWeight(.medium)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(statusBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(statusBorder, lineWidth: 1)
        )
    }
    
    private var statusText: String {
        switch status.uppercased() {
        case "READY": return "Ready"
        case "BUILDING": return "Building"
        case "DEPLOYING": return "Deploying"
        case "ERROR": return "Error"
        case "QUEUED": return "Queued"
        case "PASSED": return "Passed"
        case "FAILED": return "Failed"
        case "RUNNING": return "Running"
        case "STOPPED": return "Stopped"
        default: return status.prefix(1).uppercased() + status.dropFirst()
        }
    }
    
    private var statusColor: Color {
        switch status.uppercased() {
        case "READY", "PASSED", "RUNNING": return .green
        case "BUILDING", "DEPLOYING": return .blue
        case "ERROR", "FAILED", "STOPPED": return .red
        case "QUEUED": return .orange
        default: return .gray
        }
    }
    
    private var statusBackground: Color {
        switch status.uppercased() {
        case "READY", "PASSED", "RUNNING": return .green.opacity(0.1)
        case "BUILDING", "DEPLOYING": return .blue.opacity(0.1)
        case "ERROR", "FAILED", "STOPPED": return .red.opacity(0.1)
        case "QUEUED": return .orange.opacity(0.1)
        default: return .gray.opacity(0.1)
        }
    }
    
    private var statusBorder: Color {
        switch status.uppercased() {
        case "READY", "PASSED", "RUNNING": return .green
        case "BUILDING", "DEPLOYING": return .blue
        case "ERROR", "FAILED", "STOPPED": return .red
        case "QUEUED": return .orange
        default: return .gray
        }
    }
}

struct StatusBadge_Previews: PreviewProvider {
    static var previews: some View {
        HStack(spacing: 12) {
            StatusBadge("READY")
            StatusBadge("BUILDING")
            StatusBadge("ERROR")
            StatusBadge("QUEUED")
            StatusBadge("PASSED")
            StatusBadge("RUNNING")
            StatusBadge("UNKNOWN")
        }
        .padding()
        .previewLayout(.sizeThatFits)
    }
}
