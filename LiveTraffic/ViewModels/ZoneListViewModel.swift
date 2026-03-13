import Foundation
import SwiftData
import SwiftUI

// MARK: - Zone List ViewModel

/// Manages the list of saved traffic zones and handles zone CRUD operations.
@MainActor
@Observable
final class ZoneListViewModel {

    // MARK: - State

    var showingCreateSheet = false
    var zoneToDelete: TrafficZone?
    var showingDeleteConfirmation = false
    var searchText = ""

    // MARK: - Actions

    /// Deletes a zone from the model context.
    func deleteZone(_ zone: TrafficZone, from context: ModelContext) {
        context.delete(zone)
        try? context.save()
    }

    /// Confirms deletion with the user before proceeding.
    func confirmDelete(_ zone: TrafficZone) {
        zoneToDelete = zone
        showingDeleteConfirmation = true
    }

    /// Performs the confirmed deletion.
    func performDelete(from context: ModelContext) {
        guard let zone = zoneToDelete else { return }
        deleteZone(zone, from: context)
        zoneToDelete = nil
    }

    /// Filters zones by search text.
    func filteredZones(_ zones: [TrafficZone]) -> [TrafficZone] {
        if searchText.isEmpty {
            return zones.sorted { $0.createdAt > $1.createdAt }
        }
        return zones
            .filter { $0.name.localizedCaseInsensitiveContains(searchText) }
            .sorted { $0.createdAt > $1.createdAt }
    }
}
