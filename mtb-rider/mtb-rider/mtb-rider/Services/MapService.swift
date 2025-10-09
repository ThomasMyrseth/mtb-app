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
    
    func getNearbyTrails() async throws -> [Trail] {
        guard let location = getMyLocation() else {
            throw LocationError.locationNotAvailable
        }
        let trails = try await APIService.shared.fetchNearbyTrails(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, radius: 1000)
        
        print("received: \(trails)")
        return trails
    }

}

enum LocationError: Error {
    case locationNotAvailable
}
