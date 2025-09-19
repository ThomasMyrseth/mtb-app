//
//  recordLocationToDB.swift
//  mtb-watch
//
//  Created by Thomas Myrseth on 19/09/2025.
//

import Foundation
import CoreLocation
import Combine

@MainActor
class RecordingManager: ObservableObject {
    private let db = SQLiteManager()
    private let locationService = LocationManager()
    
    @Published var isRecording = false
    @Published var recordingStatus: String = "Ready"
    @Published var errorMessage: String?
    
    // Current ride tracking
    private var currentRideId: String?
    
    private func generateRideId() -> String {
        return "ride_\(UUID().uuidString.prefix(8))_\(Int(Date().timeIntervalSince1970))"
    }
    
    private func createRideDataFromLocation(_ location: CLLocation) -> RideData {
        return RideData(
            id: UUID().uuidString,
            ride_id: currentRideId ?? "unknown",
            timestamp: Int(location.timestamp.timeIntervalSince1970),
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            altitude: location.altitude,
            accuracy: location.horizontalAccuracy,
            altitude_accuracy: location.verticalAccuracy,
            heading: location.course >= 0 ? location.course : 0,
            speed: max(-1, location.speed)
        )
    }
    
    func initializeRecording() -> String {
        
        // Check for permissions
        if !CLLocationManager.locationServicesEnabled() {
            locationService.requestAlwaysLocationPermission()
            recordingStatus = "Requesting permissions"
        }
        
        // Check if we already are tracking
        if locationService.isTracking {
            print("Already tracking location")
            recordingStatus = "Already tracking"
            return "Already tracking"
        }
        
        // Generate new ride ID
        currentRideId = generateRideId()
        
        // Start location tracking
        locationService.startTracking()
        isRecording = true
        recordingStatus = "Recording started"
        
        // Set up location data observation
        setupLocationObservation()
        
        print("📍 Started new ride: \(currentRideId!)")
        return "Recording started successfully"
    }
    
    func stopRecording() -> String {
        locationService.stopTracking()
        isRecording = false
        recordingStatus = "Recording stopped"
        return "Recording stopped successfully"
    }
    
    private func setupLocationObservation() {
        // Observe location changes and automatically save to database
        // This uses key-value observation to monitor location updates
        locationService.$location
            .compactMap { $0 } // Filter out nil values
            .sink { [weak self] location in
                self?.handleLocationUpdate(location)
            }
            .store(in: &cancellables)
        
        print("Location observation setup completed")
    }
    
    private var cancellables = Set<AnyCancellable>()
    
    private func handleLocationUpdate(_ location: CLLocation) {
        // Automatically save each location update to the database
        let rideData = createRideDataFromLocation(location)
        
        // Save to database
        do {
            try db.insertRideDataPoints(rideDataPoints: [rideData])
            print("📍 Auto-saved location to DB: \(locationService.formattedCoordinates)")
        } catch {
            errorMessage = "Failed to save location: \(error.localizedDescription)"
            print("❌ Failed to save location: \(error)")
        }
    }

}
