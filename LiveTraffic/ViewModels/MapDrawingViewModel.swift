import Foundation
import SwiftUI
import MapKit
import SwiftData

// MARK: - Map Drawing ViewModel

/// Manages the polygon drawing state for the boundary creation map interface.
@MainActor
@Observable
final class MapDrawingViewModel {

    // MARK: - State

    /// Vertices placed by the user on the map.
    var vertices: [CLLocationCoordinate2D] = []

    /// Whether the user is actively placing points.
    var isDrawing = false

    /// Name for the zone being created.
    var zoneName = ""

    /// Validation error message.
    var errorMessage: String?

    /// Map camera position — defaults to San Francisco.
    var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
    )

    /// Minimum vertices required to form a valid polygon.
    private let minimumVertices = 3

    // MARK: - Computed Properties

    var canSave: Bool {
        vertices.count >= minimumVertices && !zoneName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var vertexCount: Int { vertices.count }

    var instructionText: String {
        if vertices.isEmpty {
            return "Tap the map to place boundary points"
        } else if vertices.count < minimumVertices {
            return "Place at least \(minimumVertices - vertices.count) more point\(vertices.count == 2 ? "" : "s")"
        } else {
            return "\(vertices.count) points placed — ready to save"
        }
    }

    // MARK: - Actions

    /// Adds a vertex at the given coordinate.
    func addVertex(at coordinate: CLLocationCoordinate2D) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            vertices.append(coordinate)
            errorMessage = nil
        }
    }

    /// Removes the last placed vertex.
    func undoLastVertex() {
        guard !vertices.isEmpty else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            vertices.removeLast()
        }
    }

    /// Clears all placed vertices.
    func clearAllVertices() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            vertices.removeAll()
            errorMessage = nil
        }
    }

    /// Saves the drawn boundary as a new TrafficZone.
    func saveZone(to context: ModelContext) -> Bool {
        guard canSave else {
            errorMessage = vertices.count < minimumVertices
                ? "At least \(minimumVertices) points are required."
                : "Please enter a name for the zone."
            return false
        }

        let zoneVertices = vertices.enumerated().map { index, coord in
            ZoneVertex(coordinate: coord, sortIndex: index)
        }

        let zone = TrafficZone(
            name: zoneName.trimmingCharacters(in: .whitespaces),
            vertices: zoneVertices
        )

        context.insert(zone)
        do {
            try context.save()
            return true
        } catch {
            errorMessage = "Failed to save zone: \(error.localizedDescription)"
            return false
        }
    }

    /// Resets the drawing state for reuse.
    func reset() {
        vertices.removeAll()
        zoneName = ""
        isDrawing = false
        errorMessage = nil
    }
}
