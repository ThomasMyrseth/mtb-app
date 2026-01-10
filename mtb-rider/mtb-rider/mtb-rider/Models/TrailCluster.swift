//
//  TrailCluster.swift
//  mtb-rider
//
//  Created for heatmap clustering optimization
//

import Foundation
import CoreLocation
import MapKit

/// Represents a cluster of trails that are geographically close together
/// Used for performance optimization when displaying many trails at far zoom levels
struct TrailCluster: Identifiable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
    let trails: [Trail]

    /// Number of trails in this cluster
    var count: Int {
        trails.count
    }

    /// Average popularity (number of riders) across all trails in cluster
    var averagePopularity: Int {
        guard !trails.isEmpty else { return 0 }
        let total = trails.map { $0.riddenBy.count }.reduce(0, +)
        return total / trails.count
    }

    /// Most common difficulty level in this cluster
    var primaryDifficulty: TrailDifficulty {
        guard !trails.isEmpty else { return .unknown }

        let difficultyCount = trails.reduce(into: [TrailDifficulty: Int]()) { counts, trail in
            counts[trail.difficultyLevel, default: 0] += 1
        }

        let mostCommon = difficultyCount.max { $0.value < $1.value }
        return mostCommon?.key ?? .unknown
    }

    /// Calculates the geographic bounds of all trails in this cluster
    func getBounds() -> MKCoordinateRegion {
        guard !trails.isEmpty else {
            return MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            )
        }

        var minLat = Double.infinity
        var maxLat = -Double.infinity
        var minLon = Double.infinity
        var maxLon = -Double.infinity

        for trail in trails {
            for coord in trail.locationCoordinates {
                minLat = min(minLat, coord.latitude)
                maxLat = max(maxLat, coord.latitude)
                minLon = min(minLon, coord.longitude)
                maxLon = max(maxLon, coord.longitude)
            }
        }

        let centerLat = (minLat + maxLat) / 2
        let centerLon = (minLon + maxLon) / 2
        let spanLat = (maxLat - minLat) * 1.3 // Add 30% padding
        let spanLon = (maxLon - minLon) * 1.3

        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon),
            span: MKCoordinateSpan(latitudeDelta: max(spanLat, 0.005), longitudeDelta: max(spanLon, 0.005))
        )
    }
}
