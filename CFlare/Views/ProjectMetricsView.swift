//
//  ProjectMetricsView.swift
//  CFlare
//

import SwiftUI
import Charts

struct ProjectMetricsView: View {
    let title: String
    let metrics: [MetricItem]
    
    struct MetricItem: Identifiable, Hashable {
        let id = UUID()
        let name: String
        let value: Double
        let color: Color
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .padding(.horizontal)

            Chart(metrics) { metric in
                BarMark(
                    x: .value("Metric", metric.name),
                    y: .value("Value", metric.value)
                )
                .foregroundStyle(metric.color.gradient)
                .annotation(position: .top) {
                    Text(formatValue(metric.value, for: metric.name))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .frame(height: 120)
            .padding(.horizontal)

            HStack {
                ForEach(metrics) { metric in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(metric.color)
                            .frame(width: 8, height: 8)
                        Text(metric.name)
                            .font(.caption2)
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
        .cornerRadius(10)
        .padding(.horizontal)
    }
    
    private func formatValue(_ value: Double, for metricName: String) -> String {
        switch metricName {
        case "Page Views", "Visitors", "Operations", "Queries", "Rows Read", "Rows Written", "Requests", "Errors":
            return String(format: "%.0f", value)
        case "Load Time", "CPU Time", "Duration":
            return String(format: "%.2f ms", value)
        case "Cache Hit":
            return String(format: "%.1f%%", value)
        case "Stored", "Egress", "Ingress", "Memory":
            return String(format: "%.1f MB", value)
        default:
            return String(format: "%.2f", value)
        }
    }
}
