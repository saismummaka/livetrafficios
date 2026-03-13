import SwiftUI

// MARK: - Traffic Dashboard View

/// Displays the aggregate traffic severity status with visual indicators,
/// refresh controls, and error messaging for a monitored zone.
struct TrafficDashboardView: View {
    @Bindable var monitor: TrafficMonitorViewModel
    let zone: TrafficZone

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        VStack(spacing: 16) {
            // MARK: Header
            HStack {
                Label("Traffic Status", systemImage: "chart.bar.fill")
                    .font(.headline)
                Spacer()
                if monitor.isLoading {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            // MARK: Severity Indicator
            severityCard

            // MARK: API Key Warning
            if !monitor.isAPIKeyConfigured {
                apiKeyWarning
            }

            // MARK: Error State
            if let error = monitor.errorMessage {
                errorBanner(error)
            }

            // MARK: Refresh Button
            HStack {
                if let lastRefreshed = monitor.lastRefreshed {
                    Text("Updated \(lastRefreshed, style: .relative) ago")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    monitor.refreshNow(zone: zone, context: modelContext)
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                        .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(monitor.isLoading)
            }
        }
        .cardStyle()
    }

    // MARK: - Severity Card

    private var severityCard: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(monitor.severity.backgroundTint)
                    .frame(width: 80, height: 80)

                Image(systemName: monitor.severity.systemImage)
                    .font(.system(size: 36))
                    .foregroundStyle(monitor.severity.swiftUIColor)
                    .symbolEffect(.pulse, isActive: monitor.isLoading)
            }

            Text(monitor.severity.label)
                .font(.title2.bold())
                .foregroundStyle(monitor.severity.swiftUIColor)

            Text(severityDescription)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var severityDescription: String {
        switch monitor.severity {
        case .unknown:
            return "Waiting for traffic data…"
        case .clear:
            return "Traffic is flowing freely in this zone."
        case .light:
            return "Slightly below normal speeds."
        case .moderate:
            return "Noticeable slowdowns in this area."
        case .heavy:
            return "Significant congestion detected."
        case .severe:
            return "Major delays — avoid this area if possible."
        }
    }

    // MARK: - API Key Warning

    private var apiKeyWarning: some View {
        HStack(spacing: 10) {
            Image(systemName: "key.fill")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("API Key Required")
                    .font(.subheadline.weight(.medium))
                Text("Add your free TomTom API key in TrafficAPIService.swift to enable live data.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Error Banner

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Severity Bar View

/// A horizontal bar chart showing all severity levels with the current one highlighted.
struct SeverityBarView: View {
    let currentSeverity: TrafficSeverity

    private let levels: [TrafficSeverity] = [.clear, .light, .moderate, .heavy, .severe]

    var body: some View {
        HStack(spacing: 3) {
            ForEach(levels, id: \.rawValue) { level in
                RoundedRectangle(cornerRadius: 2)
                    .fill(level == currentSeverity ? level.swiftUIColor : level.swiftUIColor.opacity(0.2))
                    .frame(height: 6)
            }
        }
    }
}

#Preview {
    VStack {
        TrafficDashboardView(
            monitor: TrafficMonitorViewModel(),
            zone: TrafficZone(name: "Preview Zone")
        )
    }
    .padding()
    .modelContainer(for: TrafficZone.self, inMemory: true)
}
