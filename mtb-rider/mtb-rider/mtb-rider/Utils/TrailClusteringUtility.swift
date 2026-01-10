//
//  TrailClusteringUtility.swift
//  mtb-rider
//
//  Grid-based clustering algorithm for trail markers
//

import Foundation
import CoreLocation
import MapKit

/// Utility for clustering trails based on geographical proximity
/// Uses a grid-based algorithm for O(n) complexity
struct TrailClusteringUtility {

    /// Clusters trails based on current zoom level
    /// - Parameters:
    ///   - trails: Array of trails to cluster
    ///   - zoomLevel: Current map zoom level
    /// - Returns: Array of trail clusters
    static func clusterTrails(_ trails: [Trail], forZoomLevel zoomLevel: ZoomLevel) -> [TrailCluster] {
        // Don't cluster at close zoom levels
        switch zoomLevel {
        case .close, .veryClose:
            return [] // Return empty - individual trails will be shown
        case .medium, .far:
            let gridSize = getGridSize(forZoomLevel: zoomLevel)
            return performGridClustering(trails, gridSize: gridSize)
        }
    }

    /// Calculates appropriate grid size based on zoom level
    /// - Parameter zoomLevel: Current zoom level
    /// - Returns: Grid size in degrees (approximately)
    private static func getGridSize(forZoomLevel zoomLevel: ZoomLevel) -> Double {
        switch zoomLevel {
        case .far:
            return 0.01 // ~1km grid cells - aggressive clustering
        case .medium:
            return 0.005 // ~500m grid cells - moderate clustering
        case .close:
            return 0.002 // ~200m grid cells (not typically used)
        case .veryClose:
            return 0.001 // ~100m grid cells (not typically used)
        }
    }

    /// Performs grid-based clustering
    /// - Parameters:
    ///   - trails: Trails to cluster
    ///   - gridSize: Size of grid cells in degrees
    /// - Returns: Array of clusters
    private static func performGridClustering(_ trails: [Trail], gridSize: Double) -> [TrailCluster] {
        guard !trails.isEmpty else { return [] }

        // Group trails by grid cell
        var gridCells: [GridCell: [Trail]] = [:]

        for trail in trails {
            guard let firstCoord = trail.coordinates.first else { continue }
            let coordinate = CLLocationCoordinate2D(latitude: firstCoord[1], longitude: firstCoord[0])
            let cell = assignToGridCell(coordinate, gridSize: gridSize)
            gridCells[cell, default: []].append(trail)
        }

        // Create clusters from grid cells
        var clusters: [TrailCluster] = []

        for (cell, trailsInCell) in gridCells {
            let centroid = calculateCentroid(for: trailsInCell)
            let cluster = TrailCluster(
                coordinate: centroid,
                trails: trailsInCell
            )
            clusters.append(cluster)
        }

        return clusters
    }

    /// Assigns a coordinate to a grid cell
    /// - Parameters:
    ///   - coordinate: Location coordinate
    ///   - gridSize: Grid cell size
    /// - Returns: Grid cell identifier
    private static func assignToGridCell(_ coordinate: CLLocationCoordinate2D, gridSize: Double) -> GridCell {
        let row = Int(floor(coordinate.latitude / gridSize))
        let col = Int(floor(coordinate.longitude / gridSize))
        return GridCell(row: row, col: col)
    }

    /// Calculates the centroid (center point) of a group of trails
    /// - Parameter trails: Trails to calculate centroid for
    /// - Returns: Centroid coordinate
    private static func calculateCentroid(for trails: [Trail]) -> CLLocationCoordinate2D {
        guard !trails.isEmpty else {
            return CLLocationCoordinate2D(latitude: 0, longitude: 0)
        }

        var totalLat: Double = 0
        var totalLon: Double = 0
        var count: Int = 0

        for trail in trails {
            guard let firstCoord = trail.coordinates.first else { continue }
            totalLat += firstCoord[1] // latitude
            totalLon += firstCoord[0] // longitude
            count += 1
        }

        guard count > 0 else {
            return CLLocationCoordinate2D(latitude: 0, longitude: 0)
        }

        return CLLocationCoordinate2D(
            latitude: totalLat / Double(count),
            longitude: totalLon / Double(count)
        )
    }
}

/// Represents a grid cell for clustering
private struct GridCell: Hashable {
    let row: Int
    let col: Int
}
