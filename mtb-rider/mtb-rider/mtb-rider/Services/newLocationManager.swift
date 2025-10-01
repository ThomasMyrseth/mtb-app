//
//  newLocationManager.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 01/10/2025.
//

import MapKit
import SwiftUI
import Combine

class NewLocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = NewLocationManager()
    @Published var currentLocation: CLLocation?
    @Published var isTracking :Bool = false
    @Published var hasAlwaysPermission : Bool = false
    
    
    private var locationManager: CLLocationManager?
    
    override init() {
        super.init()
        locationManager = CLLocationManager()
        locationManager?.desiredAccuracy = kCLLocationAccuracyBest
        locationManager?.activityType = .fitness
        locationManager?.delegate = self
    }
    
    func startTracking() {
        guard checkIfLocationServiceIsEnabled() else { return }
        guard requestAlwaysLocation() else { return }
        
        locationManager?.startUpdatingLocation()
        isTracking = true
    }
    
    func stopTracking() {
        locationManager?.stopUpdatingLocation()
        isTracking = false
    }
    
    private func checkIfLocationServiceIsEnabled() -> Bool {
        let hasLocationService = CLLocationManager.locationServicesEnabled()
        
        if hasLocationService {
            return true
        } else {
            print("Location is disabled on the entire device!")
            return false
        }
    }
    
    func requestAlwaysLocation() -> Bool {
        guard let locationManager = locationManager else {
            print("no location manager found")
            return false
        }
        
        switch locationManager.authorizationStatus {
        case .notDetermined:
            print("locationPermission is undetermined, reqyesting always...")
            locationManager.requestAlwaysAuthorization()
            hasAlwaysPermission=true
            return true
            
        case .restricted:
            print("Location is restricted by parental controls")
            return false
            
        case .denied:
            print("Location service denied. Please allow in settings")
            return false
            
        case .authorizedAlways:
            print("location authroization is already set to always")
            return true
            
        case .authorizedWhenInUse:
            print("location authroization is set to when in use, reqyesting always...")
            locationManager.requestAlwaysAuthorization()
            hasAlwaysPermission=true
            return true
            
        @unknown default:
            print("Unknown location status")
            return false
        }
    }
    
    
    
    // MARK: - CLLocationManagerDelegate
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if (checkIfLocationServiceIsEnabled()) {
            hasAlwaysPermission = (manager.authorizationStatus == .authorizedAlways)
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        // Update published property for UI
        currentLocation = location
        print("New location: \(location.coordinate.latitude), \(location.coordinate.longitude)")
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
    }
}
