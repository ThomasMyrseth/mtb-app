import Foundation
import CoreLocation
import UIKit
import Combine
import BackgroundTasks

class BackgroundLocationService: NSObject, ObservableObject {
    static let shared = BackgroundLocationService()

    private let locationManager = CLLocationManager()
    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

    @Published var isBackgroundTrackingEnabled = false

    override init() {
        super.init()
        setupLocationManager()
    }

    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 5.0
    }

    func enableBackgroundTracking() {
        guard locationManager.authorizationStatus == .authorizedAlways else {
            print("❌ Background tracking requires 'Always' location permission")
            return
        }

        locationManager.allowsBackgroundLocationUpdates = true
        locationManager.pausesLocationUpdatesAutomatically = false
        isBackgroundTrackingEnabled = true

        print("✅ Background location tracking enabled")
    }

    func disableBackgroundTracking() {
        locationManager.allowsBackgroundLocationUpdates = false
        locationManager.pausesLocationUpdatesAutomatically = true
        isBackgroundTrackingEnabled = false

        endBackgroundTask()
        print("✅ Background location tracking disabled")
    }

    func startLocationUpdates() {
        guard CLLocationManager.locationServicesEnabled() else {
            print("❌ Location services not enabled")
            return
        }

        locationManager.startUpdatingLocation()
        print("✅ Location updates started")
    }

    func stopLocationUpdates() {
        locationManager.stopUpdatingLocation()
        endBackgroundTask()
        print("✅ Location updates stopped")
    }

    private func beginBackgroundTask() {
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "LocationTracking") { [weak self] in
            self?.endBackgroundTask()
        }
    }

    private func endBackgroundTask() {
        if backgroundTask != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTask)
            backgroundTask = .invalid
        }
    }

    private func scheduleLocationSync() {
        let request = BGAppRefreshTaskRequest(identifier: "com.thomasmyrseth.mtb-rider.location-sync")
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 minutes

        do {
            try BGTaskScheduler.shared.submit(request)
            print("✅ Background location sync scheduled")
        } catch {
            print("❌ Failed to schedule background location sync: \(error)")
        }
    }
}

extension BackgroundLocationService: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }

        // Filter out invalid locations
        guard location.horizontalAccuracy < 100 && location.horizontalAccuracy > 0 else {
            print("⚠️ Location accuracy too low: \(location.horizontalAccuracy)")
            return
        }

        // Check if location is too old
        guard location.timestamp.timeIntervalSinceNow > -30 else {
            print("⚠️ Location too old: \(location.timestamp)")
            return
        }

        // If in background, start background task
        if UIApplication.shared.applicationState == .background {
            beginBackgroundTask()
        }

        // Post notification for ride tracking
        NotificationCenter.default.post(
            name: .locationUpdated,
            object: location
        )

        // If tracking a ride, save to database
        if RideService.shared.isRecording {
            Task {
                if let currentRide = RideService.shared.currentRide {
                    let rideData = RideData(rideId: currentRide.id, location: location)
                    do {
                        try await DatabaseService.shared.insertRideData(rideData)
                    } catch {
                        print("❌ Failed to save location data: \(error)")
                    }
                }
            }
        }

        // Schedule next background sync
        if UIApplication.shared.applicationState == .background {
            scheduleLocationSync()
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("❌ Background location error: \(error.localizedDescription)")
        endBackgroundTask()
    }

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        switch status {
        case .authorizedAlways:
            print("✅ Always location authorization granted")
        case .authorizedWhenInUse:
            print("⚠️ Only 'When in Use' location authorization granted")
            // Request always authorization for background tracking
            locationManager.requestAlwaysAuthorization()
        case .denied, .restricted:
            print("❌ Location authorization denied")
            disableBackgroundTracking()
        case .notDetermined:
            print("⚠️ Location authorization not determined")
        @unknown default:
            print("⚠️ Unknown location authorization status")
        }
    }
}

// MARK: - Background Task Handling

extension BackgroundLocationService {
    static func handleBackgroundLocationSync(task: BGAppRefreshTask) {
        let service = BackgroundLocationService.shared

        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }

        // Perform location sync operations
        Task {
            do {
                // Sync any pending location data to server
                // This would typically upload cached ride data
                await syncPendingRideData()
                task.setTaskCompleted(success: true)
            } catch {
                print("❌ Background sync failed: \(error)")
                task.setTaskCompleted(success: false)
            }
        }
    }

    private static func syncPendingRideData() async {
        // Placeholder for syncing local ride data to server
        // This would typically:
        // 1. Get all unsynced rides from local database
        // 2. Upload them to the server
        // 3. Mark them as synced
        print("🔄 Syncing pending ride data...")
    }
}

// MARK: - Significant Location Changes

extension BackgroundLocationService {
    func startSignificantLocationChangeMonitoring() {
        guard CLLocationManager.significantLocationChangeMonitoringAvailable() else {
            print("❌ Significant location change monitoring not available")
            return
        }

        locationManager.startMonitoringSignificantLocationChanges()
        print("✅ Significant location change monitoring started")
    }

    func stopSignificantLocationChangeMonitoring() {
        locationManager.stopMonitoringSignificantLocationChanges()
        print("✅ Significant location change monitoring stopped")
    }
}

// MARK: - Visit Monitoring

extension BackgroundLocationService {
    func startVisitMonitoring() {
        guard locationManager.authorizationStatus == .authorizedAlways else {
            print("❌ Visit monitoring requires 'Always' location permission")
            return
        }

        locationManager.startMonitoringVisits()
        print("✅ Visit monitoring started")
    }

    func stopVisitMonitoring() {
        locationManager.stopMonitoringVisits()
        print("✅ Visit monitoring stopped")
    }

    func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit) {
        print("📍 Visit detected: \(visit)")
        // Handle visit for potential ride start/end detection
    }
}
