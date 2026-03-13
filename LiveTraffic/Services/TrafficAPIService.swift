import Foundation
import CoreLocation

// MARK: - Traffic API Service

/// Fetches live traffic flow data from the TomTom Traffic Flow API.
/// Requires a free-tier API key from https://developer.tomtom.com
///
/// The service queries flow segment data across a grid of sample points
/// within the zone's bounding box, then aggregates results into a single
/// severity rating.
final class TrafficAPIService {

    // MARK: - Configuration

    /// Replace with your TomTom API key. Obtain one free at developer.tomtom.com
    static let apiKey = "YOUR_TOMTOM_API_KEY"

    private static let baseURL = "https://api.tomtom.com/traffic/services/4/flowSegmentData/relative0/10/json"

    /// Maximum sample points per bounding box query to stay within free-tier limits.
    private static let maxSamplePoints = 9

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Public API

    /// Fetches traffic data for the given zone and returns an aggregate severity.
    /// - Parameter zone: The traffic zone with defined boundary vertices.
    /// - Returns: Aggregated `TrafficSeverity` for the zone.
    func fetchTrafficSeverity(for zone: TrafficZone) async throws -> TrafficSeverity {
        guard let bbox = zone.boundingBox else {
            throw TrafficAPIError.invalidBoundary
        }

        let samplePoints = generateSamplePoints(
            minLat: bbox.minLat,
            minLon: bbox.minLon,
            maxLat: bbox.maxLat,
            maxLon: bbox.maxLon
        )

        guard !samplePoints.isEmpty else {
            throw TrafficAPIError.invalidBoundary
        }

        // Fetch flow data for each sample point concurrently.
        let ratios = try await withThrowingTaskGroup(of: Double?.self) { group in
            for point in samplePoints {
                group.addTask { [weak self] in
                    try await self?.fetchFlowRatio(at: point)
                }
            }

            var collected: [Double] = []
            for try await ratio in group {
                if let ratio {
                    collected.append(ratio)
                }
            }
            return collected
        }

        guard !ratios.isEmpty else {
            throw TrafficAPIError.noDataAvailable
        }

        let averageRatio = ratios.reduce(0.0, +) / Double(ratios.count)
        return severity(from: averageRatio)
    }

    // MARK: - Private Helpers

    /// Generates a grid of sample points within the bounding box.
    private func generateSamplePoints(
        minLat: Double,
        minLon: Double,
        maxLat: Double,
        maxLon: Double
    ) -> [CLLocationCoordinate2D] {
        let gridSize = 3
        let latStep = (maxLat - minLat) / Double(gridSize + 1)
        let lonStep = (maxLon - minLon) / Double(gridSize + 1)

        var points: [CLLocationCoordinate2D] = []
        for row in 1...gridSize {
            for col in 1...gridSize {
                let lat = minLat + latStep * Double(row)
                let lon = minLon + lonStep * Double(col)
                points.append(CLLocationCoordinate2D(latitude: lat, longitude: lon))
                if points.count >= Self.maxSamplePoints { return points }
            }
        }
        return points
    }

    /// Fetches flow segment data for a single point, returns currentSpeed/freeFlowSpeed ratio.
    private func fetchFlowRatio(at point: CLLocationCoordinate2D) async throws -> Double {
        var components = URLComponents(string: Self.baseURL)
        components?.queryItems = [
            URLQueryItem(name: "key", value: Self.apiKey),
            URLQueryItem(name: "point", value: "\(point.latitude),\(point.longitude)"),
            URLQueryItem(name: "unit", value: "MPH"),
            URLQueryItem(name: "thickness", value: "1")
        ]

        guard let url = components?.url else {
            throw TrafficAPIError.invalidURL
        }

        let (data, response) = try await session.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw TrafficAPIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw TrafficAPIError.httpError(statusCode: httpResponse.statusCode)
        }

        let flowData = try JSONDecoder().decode(FlowSegmentResponse.self, from: data)
        let current = flowData.flowSegmentData.currentSpeed
        let freeFlow = flowData.flowSegmentData.freeFlowSpeed

        guard freeFlow > 0 else { return 1.0 }
        return current / freeFlow
    }

    /// Maps a speed ratio (currentSpeed / freeFlowSpeed) to a severity level.
    /// Ratio of 1.0 means traffic is flowing at free-flow speed (clear).
    private func severity(from ratio: Double) -> TrafficSeverity {
        switch ratio {
        case 0.85...:       return .clear
        case 0.65..<0.85:   return .light
        case 0.45..<0.65:   return .moderate
        case 0.25..<0.45:   return .heavy
        default:            return .severe
        }
    }
}

// MARK: - API Response Models

struct FlowSegmentResponse: Decodable {
    let flowSegmentData: FlowSegmentData
}

struct FlowSegmentData: Decodable {
    let currentSpeed: Double
    let freeFlowSpeed: Double
    let currentTravelTime: Double
    let freeFlowTravelTime: Double
    let confidence: Double

    enum CodingKeys: String, CodingKey {
        case currentSpeed, freeFlowSpeed, currentTravelTime, freeFlowTravelTime, confidence
    }
}

// MARK: - API Errors

enum TrafficAPIError: LocalizedError {
    case invalidBoundary
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int)
    case noDataAvailable
    case apiKeyMissing

    var errorDescription: String? {
        switch self {
        case .invalidBoundary:
            return "The zone boundary is invalid or has no vertices."
        case .invalidURL:
            return "Failed to construct the API request URL."
        case .invalidResponse:
            return "Received an invalid response from the server."
        case .httpError(let code):
            return "Server returned HTTP \(code)."
        case .noDataAvailable:
            return "No traffic data available for this area."
        case .apiKeyMissing:
            return "TomTom API key is not configured."
        }
    }
}
