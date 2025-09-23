import SwiftUI
import MapKit

struct RecordView: View {
    @EnvironmentObject var rideService: RideService
    @EnvironmentObject var locationManager: LocationManager
    @State private var showingRideComplete = false
    @State private var showingPermissionAlert = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if rideService.isRecording {
                    RecordingInterfaceView()
                } else {
                    StartRideView()
                }
            }
            .navigationTitle("Record")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Location Permission Required", isPresented: $showingPermissionAlert) {
                Button("Settings") {
                    if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(settingsUrl)
                    }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("MTB Rider needs location access to track your rides. Please enable location permissions in Settings.")
            }
            .onReceive(NotificationCenter.default.publisher(for: .locationPermissionChanged)) { _ in
                if locationManager.authorizationStatus == .denied || locationManager.authorizationStatus == .restricted {
                    showingPermissionAlert = true
                }
            }
        }
    }
}

struct StartRideView: View {
    @EnvironmentObject var rideService: RideService
    @EnvironmentObject var locationManager: LocationManager
    @State private var rideTitle = "My Ride"
    @State private var rideDescription = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // Header
                VStack(spacing: 16) {
                    Image(systemName: "bicycle")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)

                    Text("Ready to Ride?")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Track your mountain biking adventure")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)

                // Ride Details Form
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Ride Title")
                            .font(.headline)

                        TextField("Enter ride title", text: $rideTitle)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Description (Optional)")
                            .font(.headline)

                        TextField("Describe your ride...", text: $rideDescription, axis: .vertical)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .lineLimit(3...5)
                    }
                }
                .padding(.horizontal, 20)

                // Location Status
                LocationStatusView()

                // Start Button
                Button(action: startRide) {
                    HStack {
                        Image(systemName: "play.circle.fill")
                            .font(.title2)
                        Text("Start Ride")
                            .font(.title2)
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(canStartRide ? Color.green : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(15)
                }
                .disabled(!canStartRide)
                .padding(.horizontal, 20)

                Spacer()
            }
        }
        .alert("Error", isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
    }

    private var canStartRide: Bool {
        locationManager.authorizationStatus == .authorizedAlways ||
        locationManager.authorizationStatus == .authorizedWhenInUse
    }

    private func startRide() {
        Task {
            do {
                try await rideService.startNewRide(
                    title: rideTitle.isEmpty ? "My Ride" : rideTitle,
                    description: rideDescription.isEmpty ? nil : rideDescription
                )
            } catch {
                await MainActor.run {
                    alertMessage = error.localizedDescription
                    showingAlert = true
                }
            }
        }
    }
}

struct RecordingInterfaceView: View {
    @EnvironmentObject var rideService: RideService
    @State private var showingEndRide = false

    var body: some View {
        VStack(spacing: 0) {
            // Map View
            RideMapView(rideData: rideService.rideData)
                .frame(height: 300)

            // Stats Section
            VStack(spacing: 20) {
                // Time
                VStack {
                    Text("TIME")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(rideService.formatTime(rideService.elapsedTime))
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                }

                // Stats Grid
                HStack(spacing: 20) {
                    StatCard(
                        title: "Distance",
                        value: rideService.formatDistance(rideService.totalDistance),
                        icon: "location"
                    )

                    StatCard(
                        title: "Speed",
                        value: rideService.formatSpeed(rideService.currentSpeed),
                        icon: "speedometer"
                    )

                    StatCard(
                        title: "Avg Speed",
                        value: rideService.formatSpeed(rideService.averageSpeed),
                        icon: "chart.line.uptrend.xyaxis"
                    )
                }

                // Control Buttons
                HStack(spacing: 30) {
                    Button(action: pauseRide) {
                        Image(systemName: "pause.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.orange)
                    }

                    Button(action: { showingEndRide = true }) {
                        Image(systemName: "stop.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.red)
                    }
                }
                .padding(.top, 20)
            }
            .padding()
            .background(Color(.systemBackground))

            Spacer()
        }
        .sheet(isPresented: $showingEndRide) {
            if let currentRide = rideService.currentRide {
                EndRideView(ride: currentRide)
            }
        }
    }

    private func pauseRide() {
        Task {
            try await rideService.pauseRide()
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)

            Text(value)
                .font(.headline)
                .fontWeight(.semibold)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(10)
    }
}

struct LocationStatusView: View {
    @EnvironmentObject var locationManager: LocationManager

    var body: some View {
        HStack {
            Image(systemName: locationIcon)
                .foregroundColor(locationColor)

            Text(locationText)
                .font(.subheadline)
                .foregroundColor(locationColor)

            Spacer()

            if locationManager.authorizationStatus == .notDetermined {
                Button("Enable Location") {
                    locationManager.requestLocationPermission()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(10)
        .padding(.horizontal, 20)
    }

    private var locationIcon: String {
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            return "location.fill"
        case .denied, .restricted:
            return "location.slash.fill"
        case .notDetermined:
            return "location"
        @unknown default:
            return "location"
        }
    }

    private var locationColor: Color {
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            return .green
        case .denied, .restricted:
            return .red
        case .notDetermined:
            return .orange
        @unknown default:
            return .gray
        }
    }

    private var locationText: String {
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            return "Location enabled"
        case .denied, .restricted:
            return "Location access denied"
        case .notDetermined:
            return "Location permission needed"
        @unknown default:
            return "Location status unknown"
        }
    }
}

#Preview {
    RecordView()
        .environmentObject(RideService.shared)
        .environmentObject(LocationManager.shared)
}