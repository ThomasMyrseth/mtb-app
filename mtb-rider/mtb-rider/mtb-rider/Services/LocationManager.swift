import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = LocationManager()

    private let locationManager = CLLocationManager()
    private var lastKnownLocation: CLLocation?

    @Published var currentLocation: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isTracking = false
    @Published var locationError: LocationError?

    // Configuration
    var desiredAccuracy: CLLocationAccuracy = kCLLocationAccuracyBest
    var distanceFilter: CLLocationDistance = 5.0 // meters

    override init() {
        super.init()
        setupLocationManager()
    }

    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = desiredAccuracy
        locationManager.distanceFilter = distanceFilter
        authorizationStatus = locationManager.authorizationStatus
    }

    // MARK: - Public Methods

    func requestLocationPermission() {
        switch authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            locationError = .permissionDenied
        case .authorizedWhenInUse:
            locationManager.requestAlwaysAuthorization()
        case .authorizedAlways:
            break
        @unknown default:
            break
        }
    }

    func startTracking() {
        guard authorizationStatus == .authorizedAlways || authorizationStatus == .authorizedWhenInUse else {
            locationError = .permissionDenied
            return
        }

        guard CLLocationManager.locationServicesEnabled() else {
            locationError = .locationServicesDisabled
            return
        }

        isTracking = true
        locationError = nil

        locationManager.startUpdatingLocation()

        // For background tracking, request always authorization
        if authorizationStatus == .authorizedAlways {
            locationManager.allowsBackgroundLocationUpdates = true
            locationManager.pausesLocationUpdatesAutomatically = false
        }

        print("✅ Location tracking started")
    }

    func stopTracking() {
        isTracking = false
        locationManager.stopUpdatingLocation()
        locationManager.allowsBackgroundLocationUpdates = false
        locationManager.pausesLocationUpdatesAutomatically = true
        print("✅ Location tracking stopped")
    }

    func requestCurrentLocation() {
        guard authorizationStatus == .authorizedAlways || authorizationStatus == .authorizedWhenInUse else {
            locationError = .permissionDenied
            return
        }

        locationManager.requestLocation()
    }

    // MARK: - CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }

        // Filter out invalid locations
        guard location.horizontalAccuracy < 100 && location.horizontalAccuracy > 0 else {
            print("⚠️ Location accuracy too low: \(location.horizontalAccuracy)")
            return
        }

        // Check if location is too old (more than 30 seconds)
        guard location.timestamp.timeIntervalSinceNow > -30 else {
            print("⚠️ Location too old: \(location.timestamp)")
            return
        }

        DispatchQueue.main.async {
            self.currentLocation = location
            self.lastKnownLocation = location
            self.locationError = nil
        }

        // Post notification for ride tracking
        NotificationCenter.default.post(
            name: .locationUpdated,
            object: location
        )
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("❌ Location error: \(error.localizedDescription)")

        DispatchQueue.main.async {
            if let clError = error as? CLError {
                switch clError.code {
                case .denied:
                    self.locationError = .permissionDenied
                case .network:
                    self.locationError = .networkError
                case .locationUnknown:
                    self.locationError = .locationUnavailable
                default:
                    self.locationError = .unknown(error.localizedDescription)
                }
            } else {
                self.locationError = .unknown(error.localizedDescription)
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        DispatchQueue.main.async {
            self.authorizationStatus = status
        }

        switch status {
        case .notDetermined:
            break
        case .restricted, .denied:
            DispatchQueue.main.async {
                self.locationError = .permissionDenied
                self.isTracking = false
            }
            locationManager.stopUpdatingLocation()
        case .authorizedWhenInUse:
            print("✅ Location permission: When in use")
        case .authorizedAlways:
            print("✅ Location permission: Always")
        @unknown default:
            break
        }
    }

    // MARK: - Utility Methods

    func calculateDistance(from startLocation: CLLocation, to endLocation: CLLocation) -> CLLocationDistance {
        return startLocation.distance(from: endLocation)
    }

    func calculateSpeed(for locations: [CLLocation]) -> CLLocationSpeed {
        guard locations.count >= 2 else { return 0 }

        var totalDistance: CLLocationDistance = 0
        var totalTime: TimeInterval = 0

        for i in 1..<locations.count {
            let distance = locations[i-1].distance(from: locations[i])
            let time = locations[i].timestamp.timeIntervalSince(locations[i-1].timestamp)

            totalDistance += distance
            totalTime += time
        }

        guard totalTime > 0 else { return 0 }
        return totalDistance / totalTime
    }

    func isLocationAccurate(_ location: CLLocation) -> Bool {
        return location.horizontalAccuracy <= 20 && location.horizontalAccuracy > 0
    }
}

// MARK: - LocationError

enum LocationError: Error, LocalizedError {
    case permissionDenied
    case locationServicesDisabled
    case networkError
    case locationUnavailable
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Location permission denied. Please enable location access in Settings."
        case .locationServicesDisabled:
            return "Location services are disabled. Please enable them in Settings."
        case .networkError:
            return "Unable to get location due to network error."
        case .locationUnavailable:
            return "Current location is unavailable."
        case .unknown(let message):
            return "Location error: \(message)"
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let locationUpdated = Notification.Name("locationUpdated")
    static let locationPermissionChanged = Notification.Name("locationPermissionChanged")
}
