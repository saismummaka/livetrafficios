import Foundation
import SwiftData
import CoreLocation

// MARK: - TrafficZone Model

/// Represents a user-defined geographic boundary for traffic monitoring.
/// Persisted via SwiftData with an ordered list of coordinate vertices.
@Model
final class TrafficZone {
    var id: UUID
    var name: String
    var createdAt: Date
    var isMonitoring: Bool

    /// Ordered polygon vertices stored as persistable coordinate pairs.
    @Relationship(deleteRule: .cascade)
    var vertices: [ZoneVertex]

    /// Cached severity from the last successful traffic fetch.
    var lastSeverity: TrafficSeverity
    var lastUpdated: Date?

    init(
        name: String,
        vertices: [ZoneVertex] = [],
        isMonitoring: Bool = false
    ) {
        self.id = UUID()
        self.name = name
        self.createdAt = Date()
        self.isMonitoring = isMonitoring
        self.vertices = vertices
        self.lastSeverity = .unknown
        self.lastUpdated = nil
    }

    /// Convenience accessor to convert stored vertices into CLLocationCoordinate2D array.
    var coordinates: [CLLocationCoordinate2D] {
        vertices
            .sorted { $0.sortIndex < $1.sortIndex }
            .map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
    }

    /// Returns the geographic center of the polygon for map positioning.
    var center: CLLocationCoordinate2D {
        let coords = coordinates
        guard !coords.isEmpty else {
            return CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
        }
        let latSum = coords.reduce(0.0) { $0 + $1.latitude }
        let lonSum = coords.reduce(0.0) { $0 + $1.longitude }
        return CLLocationCoordinate2D(
            latitude: latSum / Double(coords.count),
            longitude: lonSum / Double(coords.count)
        )
    }

    /// Approximate bounding box for API queries.
    var boundingBox: (minLat: Double, minLon: Double, maxLat: Double, maxLon: Double)? {
        let coords = coordinates
        guard !coords.isEmpty else { return nil }
        let lats = coords.map(\.latitude)
        let lons = coords.map(\.longitude)
        return (
            minLat: lats.min()!,
            minLon: lons.min()!,
            maxLat: lats.max()!,
            maxLon: lons.max()!
        )
    }
}

// MARK: - ZoneVertex Model

/// A single coordinate vertex within a polygon boundary.
@Model
final class ZoneVertex {
    var latitude: Double
    var longitude: Double
    var sortIndex: Int

    init(latitude: Double, longitude: Double, sortIndex: Int) {
        self.latitude = latitude
        self.longitude = longitude
        self.sortIndex = sortIndex
    }

    convenience init(coordinate: CLLocationCoordinate2D, sortIndex: Int) {
        self.init(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            sortIndex: sortIndex
        )
    }
}

// MARK: - Traffic Severity

/// Aggregate congestion level for a monitored zone.
enum TrafficSeverity: Int, Codable, CaseIterable {
    case unknown = 0
    case clear = 1
    case light = 2
    case moderate = 3
    case heavy = 4
    case severe = 5

    var label: String {
        switch self {
        case .unknown:  return "Unknown"
        case .clear:    return "Clear"
        case .light:    return "Light"
        case .moderate: return "Moderate"
        case .heavy:    return "Heavy"
        case .severe:   return "Severe"
        }
    }

    var systemImage: String {
        switch self {
        case .unknown:  return "questionmark.circle"
        case .clear:    return "checkmark.circle.fill"
        case .light:    return "car.fill"
        case .moderate: return "car.2.fill"
        case .heavy:    return "exclamationmark.triangle.fill"
        case .severe:   return "xmark.octagon.fill"
        }
    }

    var color: String {
        switch self {
        case .unknown:  return "secondary"
        case .clear:    return "green"
        case .light:    return "mint"
        case .moderate: return "yellow"
        case .heavy:    return "orange"
        case .severe:   return "red"
        }
    }
}
