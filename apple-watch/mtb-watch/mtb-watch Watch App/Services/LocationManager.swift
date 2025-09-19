import Foundation
import CoreLocation

@MainActor
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    
    @Published var location: CLLocation?
    @Published var isTracking = false
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var locationError: String?
    @Published var backgroundLocationEnabled = false
    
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
    }
    
    func requestAlwaysLocationPermission() {
        // For fitness apps that need background tracking
        locationManager.requestAlwaysAuthorization()
    }
    
    func startTracking() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            locationError = "Location permission not granted"
            return
        }
        
        locationManager.startUpdatingLocation()
        isTracking = true
        locationError = nil
        print("📍 Fitness location tracking started with activity type: fitness, auto-pause: off")
    }
    
    func stopTracking() {
        locationManager.stopUpdatingLocation()
        isTracking = false
        print("📍 Location tracking stopped")
    }
    
    func getCurrentLocation() {
        locationManager.requestLocation()
    }
    
    func enableBackgroundLocationUpdates(_ enable: Bool) {
        #if !os(watchOS)
        locationManager.allowsBackgroundLocationUpdates = enable
        #endif
        backgroundLocationEnabled = enable
        print("📍 Background location updates: \(enable ? "enabled" : "disabled")")
    }
    
    // MARK: - CLLocationManagerDelegate
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let newLocation = locations.last else { return }
        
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
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationError = "Location error: \(error.localizedDescription)"
        print("❌ Location error: \(error)")
    }
    
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        authorizationStatus = status
        
        switch status {
        case .notDetermined:
            print("📍 Location permission: Not determined")
        case .restricted, .denied:
            locationError = "Location access denied"
            print("❌ Location permission denied")
        case .authorizedWhenInUse, .authorizedAlways:
            locationError = nil
            print("✅ Location permission granted")
        @unknown default:
            print("📍 Unknown location permission status")
        }
    }
}
