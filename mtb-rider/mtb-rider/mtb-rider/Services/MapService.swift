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
    @Published var locationService: NewLocationManager
    
    private init() {
        self.locationService = NewLocationManager()
    }
    
    func getMyLocation() -> CLLocation? {
        return locationService.currentLocation
    }
    
    func getNearbyTrails() async throws -> [Trail] {
        guard let location = getMyLocation() else {
            throw LocationError.locationNotAvailable
        }
        return try await APIService.shared.fetchNearbyTrails(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, radius: 1000)
    }
    
    func getNearbyRides() async throws -> [Ride] {
        guard let location = getMyLocation() else {
            throw LocationError.locationNotAvailable
        }
        
        APIService.shared.
    }
}

enum LocationError: Error {
    case locationNotAvailable
}
