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
    @Published var isTracking: Bool = false
    @Published var hasAlwaysPermission: Bool = false
    @Published var hasWhenInUsePermission: Bool = false
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined // NEW: Track current status
    
    private var locationManager: CLLocationManager?
    private var pendingStartTracking = false // NEW: Track if we're waiting to start tracking after permission grant
    
    override init() {
        super.init()
        setupLocationManager()
    }
    
    // NEW: Separate setup function for better organization
    private func setupLocationManager() {
        locationManager = CLLocationManager()
        locationManager?.desiredAccuracy = kCLLocationAccuracyBest
        locationManager?.activityType = .fitness
        locationManager?.delegate = self
        
        // NEW: Initialize authorization status
        if let manager = locationManager {
            authorizationStatus = manager.authorizationStatus
            updatePermissionFlags()
        }
    }
    
    // CHANGED: Improved startTracking with better state management
    func startTracking() {
        guard checkIfLocationServiceIsEnabled() else {
            print("Location services disabled on device")
            return
        }
        
        guard let locationManager = locationManager else { return }
        
        switch locationManager.authorizationStatus {
            case .authorizedAlways, .authorizedWhenInUse:
                // We have permission, start tracking immediately
                locationManager.startUpdatingLocation()
                isTracking = true
                print("Started location tracking")
                
            case .notDetermined:
                // NEW: Set flag to start tracking once permission is granted
                pendingStartTracking = true
                print("Permission not determined - requesting when-in-use first")
                requestWhenInUsePermission()
                
            case .denied, .restricted:
                print("Cannot start tracking: insufficient location permissions")
                // NEW: Offer to open settings
                offerToOpenSettings()
                
            @unknown default:
                print("Unknown authorization status")
        }
    }
    
    func stopTracking() {
        locationManager?.stopUpdatingLocation()
        isTracking = false
        pendingStartTracking = false // NEW: Reset pending flag
        print("Stopped location tracking")
    }
    
    private func checkIfLocationServiceIsEnabled() -> Bool {
        return CLLocationManager.locationServicesEnabled()
    }
    
    // CHANGED: Simplified permission requests - removed return values since they're async
    func requestAlwaysLocation() {
        guard let locationManager = locationManager else {
            print("No location manager found")
            return
        }
        
        switch locationManager.authorizationStatus {
        case .notDetermined:
            print("Requesting always location permission...")
            locationManager.requestAlwaysAuthorization()
            
        case .authorizedWhenInUse:
            print("Requesting upgrade to always permission...")
            locationManager.requestAlwaysAuthorization()
            
        case .authorizedAlways:
            print("Already have always permission")
            hasAlwaysPermission = true
            
        case .denied, .restricted:
            print("Location permission denied or restricted")
            offerToOpenSettings()
            
        @unknown default:
            print("Unknown location status")
        }
    }
    
    func requestWhenInUsePermission() {
        guard let locationManager = locationManager else {
            print("No location manager found")
            return
        }
        
        switch locationManager.authorizationStatus {
        case .notDetermined:
            print("Requesting when-in-use location permission...")
            locationManager.requestWhenInUseAuthorization()
            
        case .authorizedWhenInUse, .authorizedAlways:
            print("Already have location permission")
            updatePermissionFlags()
            
        case .denied, .restricted:
            print("Location permission denied or restricted")
            offerToOpenSettings()
            
        @unknown default:
            print("Unknown location status")
        }
    }
    
    // NEW: Helper function to update permission flags
    private func updatePermissionFlags() {
        guard let locationManager = locationManager else { return }
        
        hasAlwaysPermission = (locationManager.authorizationStatus == .authorizedAlways)
        hasWhenInUsePermission = (locationManager.authorizationStatus == .authorizedWhenInUse || locationManager.authorizationStatus == .authorizedAlways)
        authorizationStatus = locationManager.authorizationStatus
    }
    
    // NEW: Offer to open app settings when permission is denied
    private func offerToOpenSettings() {
        DispatchQueue.main.async {
            // You can show an alert here or directly open settings
            // For now, we'll just print a message
            print("Please enable location permissions in Settings")
            
            // Optional: Open app settings directly
            if let url = URL(string: UIApplication.openSettingsURLString) {
                if UIApplication.shared.canOpenURL(url) {
                    UIApplication.shared.open(url)
                }
            }
        }
    }
    
    // MARK: - CLLocationManagerDelegate
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        print("Authorization status changed to: \(manager.authorizationStatus.rawValue)")
        
        // NEW: Update our published properties
        updatePermissionFlags()
        
        if checkIfLocationServiceIsEnabled() {
            switch manager.authorizationStatus {
            case .authorizedAlways, .authorizedWhenInUse:
                print("Location permission granted")
                
                // NEW: Start tracking if we were waiting for permission
                if pendingStartTracking {
                    manager.startUpdatingLocation()
                    isTracking = true
                    pendingStartTracking = false
                    print("Auto-started tracking after permission grant")
                }
                
            case .denied, .restricted:
                print("Location permission denied or restricted")
                isTracking = false
                pendingStartTracking = false
                
            case .notDetermined:
                print("Location permission not determined")
                // Do nothing - waiting for user decision
                
            @unknown default:
                break
            }
        } else {
            print("Location services disabled on device")
            hasAlwaysPermission = false
            hasWhenInUsePermission = false
            isTracking = false
            pendingStartTracking = false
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
        
        // NEW: Handle specific errors
        if let clError = error as? CLError {
            switch clError.code {
            case .denied:
                print("Location access denied by user")
                isTracking = false
            case .locationUnknown:
                print("Location temporarily unavailable")
            default:
                print("Core Location error: \(clError.code.rawValue)")
            }
        }
    }
}
