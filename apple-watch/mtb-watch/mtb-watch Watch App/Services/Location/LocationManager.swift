import Foundation
import CoreLocation
import HealthKit

@MainActor
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    
    @Published var location: CLLocation?
    @Published var isTracking = false
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var locationError: String?
    @Published var backgroundLocationEnabled = false

    private var hasRequestedInitialPermission = false

    // Current location data
    @Published var latitude: Double = 0.0
    @Published var longitude: Double = 0.0
    @Published var altitude: Double = 0.0
    @Published var speed: Double = 0.0 // m/s
    @Published var heading: Double = 0.0
    @Published var accuracy: Double = 0.0
    @Published var altitudeAccuracy: Double = 0.0
    
    // Computed properties
    var speedKmh: Double {
        speed * 3.6 // Convert m/s to km/h
    }
    
    var speedMph: Double {
        speed * 2.237 // Convert m/s to mph
    }
    
    var formattedCoordinates: String {
        String(format: "%.6f, %.6f", latitude, longitude)
    }
    
    
    
    override init() {
        super.init()
        setupLocationManager()
    }
    
    private func setupLocationManager() {
        locationManager.delegate = self
        
        // Configure for fitness/activity tracking
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = kCLDistanceFilterNone // Get all updates for fitness tracking
        
        // Enable activity type for fitness
        locationManager.activityType = .fitness
        
        // Disable auto-pause for continuous tracking (iOS/macOS only)
        #if !os(watchOS)
        locationManager.pausesLocationUpdatesAutomatically = false
        #endif
        
        // Allow background location updates if needed (iOS/macOS only)
        #if !os(watchOS)
        locationManager.allowsBackgroundLocationUpdates = false // Set to true if you need background tracking
        #endif
        
        authorizationStatus = locationManager.authorizationStatus
        
        // Request permission immediately if not determined
        if authorizationStatus == .notDetermined {
            requestLocationPermission()
        }
    }
    
    func requestLocationPermission() {
        print("requesting location permissions, current status is \(locationManager.authorizationStatus)")
    
        switch locationManager.authorizationStatus {
        case .notDetermined:
            // First request "When In Use" permission
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse:
            // Once we have "When In Use", we can request "Always"
            locationManager.requestAlwaysAuthorization()
        case .denied, .restricted:
            locationError = "Location permission denied. Please enable in Settings."
        case .authorizedAlways:
            print("Already have always authorization")
        @unknown default:
            print("Unknown authorization status")
        }
    }
    
    func requestAlwaysAuthorization() {
        // Call this after you have "When In Use" permission
        if authorizationStatus == .authorizedWhenInUse {
            locationManager.requestAlwaysAuthorization()
        } else {
            print("Need 'When In Use' permission first before requesting 'Always'")
        }
    }
    
    
    func startTracking() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            locationError = "Location permission not granted"
            return
        }
        
        locationManager.startUpdatingLocation()
        
        // Only enable background location updates on iOS/macOS, not watchOS
        #if !os(watchOS)
        if authorizationStatus == .authorizedAlways {
            locationManager.allowsBackgroundLocationUpdates = true
        }
        #endif
        
        isTracking = true
        locationError = nil
        print("📍 Fitness location tracking started with activity type: fitness, auto-pause: off")
    }
    
    func stopTracking() {
        locationManager.stopUpdatingLocation()
        isTracking = false
        print("📍 Location tracking stopped")
    }
    
    
    // MARK: - CLLocationManagerDelegate
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let newLocation = locations.last else { return }
        
        Task { @MainActor in
            location = newLocation
            latitude = newLocation.coordinate.latitude
            longitude = newLocation.coordinate.longitude
            altitude = newLocation.altitude
            speed = max(0, newLocation.speed) // Ensure non-negative
            heading = newLocation.course >= 0 ? newLocation.course : 0
            accuracy = newLocation.horizontalAccuracy
            altitudeAccuracy = newLocation.verticalAccuracy
            
            print("📍 Location updated: \(formattedCoordinates), Speed: \(String(format: "%.1f", speedKmh)) km/h")
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            locationError = "Location error: \(error.localizedDescription)"
            print("❌ Location error: \(error)")
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        Task { @MainActor in
            authorizationStatus = status
            
            switch status {
            case .notDetermined:
                print("📍 Location permission: Not determined")
                // Request permission automatically on first check, but allow manual requests too
                if !hasRequestedInitialPermission {
                    hasRequestedInitialPermission = true
                    requestLocationPermission()
                }
            case .restricted, .denied:
                locationError = "Location access denied. Please enable location services in Settings."
                print("❌ Location permission denied")
                // Stop tracking if permission is denied
                if isTracking {
                    stopTracking()
                }
            case .authorizedWhenInUse:
                locationError = nil
                print("✅ Location permission granted (when in use)")
                // Automatically request "Always" permission after getting "When In Use"
                print("📍 Requesting 'Always' authorization...")
                locationManager.requestAlwaysAuthorization()
            case .authorizedAlways:
                locationError = nil
                print("✅ Location permission granted (always)")
            @unknown default:
                print("📍 Unknown location permission status")
            }
        }
    }
}
