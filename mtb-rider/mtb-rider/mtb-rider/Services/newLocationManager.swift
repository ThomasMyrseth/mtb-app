//
//  newLocationManager.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 01/10/2025.
//

import MapKit
import SwiftUI
import Combine
internal import CoreMotion

class NewLocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = NewLocationManager()
    @Published var currentLocation: CLLocation?
    @Published var currentHeading: CLHeading?
    var currentAcceleration: CMAcceleration? // Removed @Published to stop 10Hz SwiftUI view invalidation
    @Published var isTracking: Bool = false
    @Published var isRecordingRide: Bool = false // Tracks if an active ride is using high accuracy

    @Published var hasAlwaysPermission: Bool = false
    @Published var hasWhenInUsePermission: Bool = false
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined

    private var locationManager: CLLocationManager?
    private var motionManager: CMMotionManager?
    private var pendingStartTracking = false
    private var basicTrackingCount = 0 // Reference counter for Map/Leaderboard views
    
    override init() {
        super.init()
        setupLocationManager()
    }
    
    private func setupLocationManager() {
        locationManager = CLLocationManager()
        // Filters to prevent battery drain from micro-movements
        locationManager?.distanceFilter = 5.0
        locationManager?.headingFilter = 5.0
        locationManager?.activityType = .fitness
        locationManager?.allowsBackgroundLocationUpdates = true
        locationManager?.showsBackgroundLocationIndicator = true
        locationManager?.pausesLocationUpdatesAutomatically = false
        locationManager?.delegate = self

        // Setup motion manager
        motionManager = CMMotionManager()
        motionManager?.accelerometerUpdateInterval = 0.1 // 10Hz updates

        // Initialize authorization status
        if let manager = locationManager {
            authorizationStatus = manager.authorizationStatus
            updatePermissionFlags()
        }
    }
    
    // MARK: - Lifecycle Management
    
    /// Called when the user starts recording a ride (Applies High Accuracy + Motion + Compass)
    func startRideTracking() {
        isRecordingRide = true
        updateTrackingState()
    }
    
    /// Called when the user stops or pauses a ride
    func stopRideTracking() {
        isRecordingRide = false
        updateTrackingState()
    }
    
    /// Called when opening a view that needs location (Map, Leaderboard)
    func requestBasicTracking() {
        basicTrackingCount += 1
        updateTrackingState()
    }
    
    /// Called when closing a view that needs location
    func releaseBasicTracking() {
        if basicTrackingCount > 0 {
            basicTrackingCount -= 1
        }
        updateTrackingState()
    }
    
    /// Re-evaluates what sensors should be running based on current app state
    private func updateTrackingState() {
        guard checkIfLocationServiceIsEnabled() else {
            print("Location services disabled on device")
            stopAllSensors()
            return
        }
        
        guard let locationManager = locationManager else { return }
        
        // Ensure we have permission
        let status = locationManager.authorizationStatus
        if status == .notDetermined {
            pendingStartTracking = true
            requestWhenInUsePermission()
            return
        } else if status == .denied || status == .restricted {
            offerToOpenSettings()
            stopAllSensors()
            return
        }
        
        // We have permission, apply the appropriate state
        if isRecordingRide {
            // HIGH POWER MODE: Recording Ride
            locationManager.desiredAccuracy = kCLLocationAccuracyBest
            locationManager.startUpdatingLocation()
            locationManager.startUpdatingHeading()
            startMotionUpdates()
            isTracking = true
            print("Tracking State: RIDE RECORDING ENABLED (High Accuracy + Heading + Motion)")
            
        } else if basicTrackingCount > 0 {
            // MEDIUM POWER MODE: Viewing Map or Leaderboard
            locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters // Save battery
            locationManager.startUpdatingLocation()
            locationManager.stopUpdatingHeading()
            stopMotionUpdates()
            isTracking = true
            print("Tracking State: BASIC TRACKING ENABLED (\(basicTrackingCount) views active)")
            
        } else {
            // LOW POWER MODE: Everything Off
            stopAllSensors()
        }
    }
    
    private func stopAllSensors() {
        locationManager?.stopUpdatingLocation()
        locationManager?.stopUpdatingHeading()
        stopMotionUpdates()
        isTracking = false
        pendingStartTracking = false
        print("Tracking State: ALL SENSORS DISABLED")
    }

    // Deprecated legacy tracking functions (safe-guards during migration)
    @available(*, deprecated, message: "Use requestBasicTracking/startRideTracking instead")
    func startTracking() {
        requestBasicTracking()
    }
    
    @available(*, deprecated, message: "Use releaseBasicTracking/stopRideTracking instead")
    func stopTracking() {
        releaseBasicTracking()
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
                    pendingStartTracking = false
                    updateTrackingState()
                    print("Auto-evaluated tracking state after permission grant")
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

    // MARK: - Heading Updates
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        // print("📍 Heading updated: \(newHeading.magneticHeading)° (accuracy: \(newHeading.headingAccuracy))")
        
        // Update published property for UI
        // In simulator, accuracy might be negative, so we allow it for now to avoid it being "stuck"
        currentHeading = newHeading
    }

    // MARK: - Motion Updates
    private func startMotionUpdates() {
        guard let motionManager = motionManager,
              motionManager.isDeviceMotionAvailable else {
            print("Device motion not available")
            return
        }

        // Remove [weak self] usage on currentAcceleration because it's no longer @Published
        // meaning assigning to it directly from a background thread won't crash SwiftUI.
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] (motion, error) in
            if let error = error {
                print("Motion update error: \(error)")
                return
            }

            if let motion = motion {
                self?.currentAcceleration = motion.userAcceleration
            }
        }
        print("Started motion updates")
    }

    private func stopMotionUpdates() {
        motionManager?.stopDeviceMotionUpdates()
        currentAcceleration = nil
        print("Stopped motion updates")
    }

    // MARK: - Combined Data Access
    func getCurrentRideData(for rideId: String) -> RideData? {
        guard let location = currentLocation else { return nil }

        return RideData(
            rideId: UUID(uuidString: rideId) ?? UUID(),
            location: location,
            heading: currentHeading,
            acceleration: currentAcceleration
        )
    }
}
