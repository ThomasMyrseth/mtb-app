import SwiftUI
import MapKit
import UIKit

struct RecordView: View {
    @EnvironmentObject var rideService: RideService
    @EnvironmentObject var newLocationManager: NewLocationManager
    @State private var showingRideComplete = false
    @State private var showingPermissionAlert = false
    
    var body: some View {
        VStack(spacing: 20) {
            LocationPermissionView()
            
            Text("Current position from LocationManger: lat: \(newLocationManager.currentLocation?.coordinate.latitude.description ?? "Unknown"), long: \(newLocationManager.currentLocation?.coordinate.longitude.description ?? "Unknown")")
            
            // Add your recording UI here when location permission is granted
            if (newLocationManager.hasAlwaysPermission) {
                Text("Ready to record your ride!")
                    .font(.title2)
                    .foregroundColor(.green)
            }
            
            //add startRideView
            if (newLocationManager.hasAlwaysPermission || newLocationManager.hasWhenInUsePermission) {
                ManageRideView()
            }
        }
        .padding()
    }
}



struct ManageRideView: View {
    @EnvironmentObject var rideService: RideService
    @State private var isStarting = false
    @State private var showingError = false
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(spacing: 20) {
            if rideService.isRecording {
                // Show ride controls when recording
                VStack(spacing: 16) {
                    Text("Recording Ride")
                        .font(.title2)
                        .foregroundColor(.green)
                    Text("Current position from rideservice: lat: \(rideService.currentLocation?.coordinate.latitude.description ?? "Unknown"), long: \(rideService.currentLocation?.coordinate.longitude.description ?? "Unknown")")

                    
                    HStack(spacing: 20) {
                        Button("Pause") {
                            Task {
                                do {
                                    try await rideService.pauseRide()
                                } catch {
                                    errorMessage = error.localizedDescription
                                    showingError = true
                                }
                            }
                        }
                        .disabled(isStarting)
                        
                        Button("End Ride") {
                            Task {
                                guard let currentRide = rideService.currentRide else { return }
                                do {
                                    try await rideService.endRide(ride: currentRide, isPublic: false)
                                } catch {
                                    errorMessage = error.localizedDescription
                                    showingError = true
                                }
                            }
                        }
                        .disabled(isStarting)
                    }
                }
            } else {
                // Show start button when not recording
                Button("Start Ride") {
                    Task {
                        isStarting = true
                        do {
                            try await rideService.startNewRide()
                        } catch {
                            errorMessage = error.localizedDescription
                            showingError = true
                        }
                        isStarting = false
                    }
                }
                .disabled(isStarting)
                .font(.headline)
                .foregroundColor(.white)
                .padding()
                .background(isStarting ? Color.gray : Color.green)
                .cornerRadius(10)
            }
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }
}







struct LocationPermissionView: View {
    var body: some View {
        VStack(spacing: 20) {
            // Always show current status using StatCard
            StatCard(
                title: "Has alwaysLocation Permission",
                value: NewLocationManager.shared.hasAlwaysPermission ? "Always" : "Not always",
                icon: "location.fill"
            )
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
            
            StatCard(
                title: "Has when In use permission",
                value: NewLocationManager.shared.hasWhenInUsePermission ? "yes" : "no",
                icon: "location.fill"
            )
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
            
            Button("request always") {
                NewLocationManager.shared.requestAlwaysLocation()
            }
            Button("request when in use") {
                NewLocationManager.shared.requestWhenInUsePermission()
            }
        }
    }
}
