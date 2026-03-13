import SwiftUI
import SwiftData

// MARK: - App Entry Point

/// LiveTraffic — Monitor real-time traffic congestion within custom geographic boundaries.
@main
struct LiveTrafficApp: App {
    var body: some Scene {
        WindowGroup {
            ZoneListView()
        }
        .modelContainer(for: [TrafficZone.self, ZoneVertex.self])
    }
}
