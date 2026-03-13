import Foundation
import SwiftUI
import SwiftData
import MapKit

// MARK: - Zone Detail ViewModel

/// Manages the detail view state for a single traffic zone,
/// including monitoring toggle and zone editing.
@MainActor
@Observable
final class ZoneDetailViewModel {

    // MARK: - State

    var isEditing = false
    var editedName = ""
    var showDeleteConfirmation = false

    // MARK: - Computed

    /// Returns a camera position centered on the zone's polygon.
    func cameraPosition(for zone: TrafficZone) -> MapCameraPosition {
        let center = zone.center
        let coords = zone.coordinates

        guard coords.count >= 2 else {
            return .region(MKCoordinateRegion(
                center: center,
                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            ))
        }

        // Calculate span to fit the polygon with padding.
        let lats = coords.map(\.latitude)
        let lons = coords.map(\.longitude)
        let latDelta = (lats.max()! - lats.min()!) * 1.4
        let lonDelta = (lons.max()! - lons.min()!) * 1.4

        return .region(MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(
                latitudeDelta: max(latDelta, 0.005),
                longitudeDelta: max(lonDelta, 0.005)
            )
        ))
    }

    // MARK: - Actions

    /// Toggles the monitoring state for a zone.
    func toggleMonitoring(
        for zone: TrafficZone,
        context: ModelContext,
        monitor: TrafficMonitorViewModel
    ) {
        zone.isMonitoring.toggle()
        try? context.save()

        if zone.isMonitoring {
            monitor.startMonitoring(zone: zone, context: context)
        } else {
            monitor.stopMonitoring()
        }
    }

    /// Begins editing the zone name.
    func startEditing(zone: TrafficZone) {
        editedName = zone.name
        isEditing = true
    }

    /// Saves the edited name.
    func saveName(for zone: TrafficZone, context: ModelContext) {
        let trimmed = editedName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        zone.name = trimmed
        try? context.save()
        isEditing = false
    }

    /// Deletes the zone.
    func deleteZone(_ zone: TrafficZone, context: ModelContext) {
        context.delete(zone)
        try? context.save()
    }
}
