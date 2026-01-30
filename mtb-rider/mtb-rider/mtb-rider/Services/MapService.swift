//
//  MapService.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 08/10/2025.
//
import SwiftUI
import CoreLocation
import Combine

class MapService: ObservableObject {
    static let shared = MapService()
    private var locationManager: NewLocationManager {
        NewLocationManager.shared
    }
    
    func getMyLocation() -> CLLocation? {
        return locationManager.currentLocation
    }
    
    // MARK: - Location-based methods (for backward compatibility)

    func getNearbyTrails() async throws -> NearbyTrailsResponse {
        guard let location = getMyLocation() else {
            throw LocationError.locationNotAvailable
        }
        return try await getNearbyTrails(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, radius: 1000)
    }

    func getNeabyRideData() async throws -> [NearbyRidesResponse] {
        guard let location = getMyLocation() else {
            throw LocationError.locationNotAvailable
        }
        return try await getNeabyRideData(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, radius: 1000)
    }

    // MARK: - Coordinate-based methods (for map center fetching)

    func getNearbyTrails(latitude: Double, longitude: Double, radius: Double = 1000) async throws -> NearbyTrailsResponse {
        let nearbyTrails = try await APIService.shared.fetchNearbyTrails(
            latitude: latitude,
            longitude: longitude,
            radius: radius
        )
        return nearbyTrails
    }

    func getNeabyRideData(latitude: Double, longitude: Double, radius: Double = 1000) async throws -> [NearbyRidesResponse] {
        let nearbyRideData = try await APIService.shared.fetchNearbyRides(
            latitude: latitude,
            longitude: longitude,
            radius: radius
        )
        return nearbyRideData
    }

    // MARK: - Combined heatmap + trails method

    func getHeatmapData(latitude: Double, longitude: Double, radius: Double = 10000, limit: Int = 50) async throws -> HeatmapResponse {
        return try await APIService.shared.fetchHeatmapData(
            latitude: latitude,
            longitude: longitude,
            radius: radius,
            limit: limit
        )
    }

}

enum LocationError: Error {
    case locationNotAvailable
}
