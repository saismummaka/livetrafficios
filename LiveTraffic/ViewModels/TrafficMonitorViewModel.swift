import Foundation
import SwiftUI
import SwiftData
import Combine

// MARK: - Traffic Monitor ViewModel

/// Manages traffic fetching for a single zone, including periodic refresh
/// and error handling with graceful degradation.
@MainActor
@Observable
final class TrafficMonitorViewModel {

    // MARK: - State

    var severity: TrafficSeverity = .unknown
    var isLoading = false
    var errorMessage: String?
    var lastRefreshed: Date?
    var isAPIKeyConfigured: Bool {
        TrafficAPIService.apiKey != "YOUR_TOMTOM_API_KEY"
    }

    // MARK: - Private

    private let apiService = TrafficAPIService()
    private var refreshTask: Task<Void, Never>?

    /// Refresh interval in seconds (default: 2 minutes).
    private let refreshInterval: TimeInterval = 120

    // MARK: - Actions

    /// Starts periodic traffic monitoring for the given zone.
    func startMonitoring(zone: TrafficZone, context: ModelContext) {
        stopMonitoring()

        refreshTask = Task { [weak self] in
            guard let self else { return }

            // Immediately fetch once.
            await self.fetchTraffic(for: zone, context: context)

            // Then repeat on interval.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(self.refreshInterval))
                if Task.isCancelled { break }
                await self.fetchTraffic(for: zone, context: context)
            }
        }
    }

    /// Stops the periodic monitoring loop.
    func stopMonitoring() {
        refreshTask?.cancel()
        refreshTask = nil
    }

    /// Performs a single on-demand traffic fetch.
    func refreshNow(zone: TrafficZone, context: ModelContext) {
        Task {
            await fetchTraffic(for: zone, context: context)
        }
    }

    // MARK: - Private

    private func fetchTraffic(for zone: TrafficZone, context: ModelContext) async {
        guard isAPIKeyConfigured else {
            errorMessage = "API key not configured. Add your TomTom API key in TrafficAPIService.swift"
            severity = .unknown
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let result = try await apiService.fetchTrafficSeverity(for: zone)
            severity = result
            lastRefreshed = Date()

            // Persist the severity to the model.
            zone.lastSeverity = result
            zone.lastUpdated = Date()
            try? context.save()
        } catch {
            // Graceful degradation: keep last known severity, show error.
            errorMessage = error.localizedDescription
            if severity == .unknown {
                severity = zone.lastSeverity
            }
        }

        isLoading = false
    }

    deinit {
        refreshTask?.cancel()
    }
}
