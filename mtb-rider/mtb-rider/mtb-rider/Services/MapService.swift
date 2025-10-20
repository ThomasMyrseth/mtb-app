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
    
    func getNearbyTrails() async throws -> NearbyTrailsResponse {
        guard let location = getMyLocation() else {
            throw LocationError.locationNotAvailable
        }
        let nearbyTrails = try await APIService.shared.fetchNearbyTrails(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, radius: 1000)
        
        return nearbyTrails
    }
    
    func getNeabyRideData() async throws -> [NearbyRidesResponse] {
        guard let location = getMyLocation() else {
            throw LocationError.locationNotAvailable
        }
        
        let nearbyRideData = try await APIService.shared.fetchNearbyRides(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, radius: 1000)
        
        print("mapservoce ridedata: \(nearbyRideData.count)")
        
        return nearbyRideData
    }

}

enum LocationError: Error {
    case locationNotAvailable
}
