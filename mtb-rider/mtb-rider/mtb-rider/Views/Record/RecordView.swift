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
            
            //add startRideView
            if (newLocationManager.hasAlwaysPermission) {
                ManageRideView()
            }
        }
        .padding()
    }
}



struct ManageRideView: View {
    @EnvironmentObject var rideService: RideService
    @EnvironmentObject var newLocationManager: NewLocationManager
    @State private var isStarting = false
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isPulsing = false
    @State private var colorPulse = false
    @State private var recordingDotPulsing = false
    @State private var recordingDotColorPulse = false
    @State private var showingEndRideModal = false
    
    var body: some View {
        VStack(spacing: 20) {
            if rideService.isRecording {
                // Show recording UI with stats
                VStack(spacing: 24) {
                    // Status indicator
                    HStack {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 12, height: 12)
                            .scaleEffect(recordingDotPulsing ? 1.5 : 1.0)
                            .opacity(recordingDotColorPulse ? 0.5 : 1.0)
                            .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: recordingDotPulsing)
                            .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: recordingDotColorPulse)
                        Text("Recording Ride")
                            .font(.title2)
                            .fontWeight(.semibold)
                    }
                    .onAppear {
                        recordingDotPulsing = true
                        recordingDotColorPulse = true
                    }
                    
                    // Bento Grid Stats
                    VStack(spacing: 16) {
                        // Clock on top - full width
                        BentoStatCard(
                            icon: "clock.fill",
                            label: "Time",
                            value: formatTime(RideService.shared.elapsedTime),
                            color: .blue,
                            isLarge: true
                        )
                        
                        // Coordinates - full width
                        BentoStatCard(
                            icon: "mappin.and.ellipse",
                            label: "Current Location",
                            value: formatCoordinates(newLocationManager.currentLocation?.coordinate),
                            color: .green,
                            isLarge: true
                        )
                        
                        // Speed and Distance side by side
                        HStack(spacing: 16) {
                            BentoStatCard(
                                icon: "location.fill",
                                label: "Distance",
                                value: String(format: "%.2f km", (rideService.totalDistance) / 1000),
                                color: .orange,
                                isLarge: false
                            )
                            
                            if let speed = newLocationManager.currentLocation?.speed, speed >= 0 {
                                BentoStatCard(
                                    icon: "speedometer",
                                    label: "Speed",
                                    value: String(format: "%.1f km/h", speed * 3.6),
                                    color: .purple,
                                    isLarge: false
                                )
                            } else {
                                BentoStatCard(
                                    icon: "speedometer",
                                    label: "Speed",
                                    value: "-- km/h",
                                    color: .purple,
                                    isLarge: false
                                )
                            }
                        }
                    }
                    
                    Spacer()
                    
                    // Control buttons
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
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.yellow)
                        .cornerRadius(12)
                        
                        Button("End") {
                            Task {
                                do {
                                    try await rideService.endRide() //stop GPS tracking
                                    showingEndRideModal = true
                                } catch {
                                    print("Error ending ride: \(error)")
                                    errorMessage = error.localizedDescription
                                    showingError = true
                                }
                            }
                        }
                        .disabled(isStarting)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.red)
                        .cornerRadius(12)
                    }
                }
            } else if newLocationManager.hasAlwaysPermission {
                // Show big green start button
                VStack(spacing: 20) {
                    Spacer()
                    
                    Button(action: {
                        Task {
                            isStarting = true
                            do {
                                if (rideService.currentRide?.status == .paused) {
                                    try await rideService.resumeRide()
                                } else {
                                    try await rideService.startNewRide()
                                }
                            } catch {
                                errorMessage = error.localizedDescription
                                showingError = true
                            }
                            isStarting = false
                        }
                    }) {
                        VStack(spacing: 12) {
                            Image(systemName: isStarting ? "hourglass" : "record.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.white)
                            
                            Text(isStarting ? "Starting..." : rideService.currentRide?.status == .paused ? "Resume ride" : "Start ride")
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                        }
                        .frame(width: 200, height: 200)
                        .background(
                            Circle()
                                .fill(isStarting ? Color.gray : (colorPulse ? Color.green.opacity(0.7) : Color.green))
                                .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                        )
                    }
                    .id("start-button-\(rideService.currentRide?.status!.rawValue ?? "none")")
                    .disabled(isStarting)
                    .scaleEffect(isStarting ? 0.95 : (isPulsing ? 1.05 : 1.0))
                    .animation(.easeInOut(duration: 0.1), value: isStarting)
                    .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: isPulsing)
                    .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: colorPulse)
                    .onAppear {
                        if !isStarting {
                            isPulsing = true
                            colorPulse = true
                        }
                    }
                    .onChange(of: isStarting) { _, newValue in
                        isPulsing = !newValue
                        colorPulse = !newValue
                    }
                    .onChange(of: rideService.currentRide?.status) { _, _ in
                        if !isStarting {
                            isPulsing = true
                            colorPulse = true
                        }
                    }
                    
                    Text(rideService.currentRide?.status == .paused ? "Tap to resume your ride" : "Tap to start a new ride")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                }
            }
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
        .sheet(isPresented: $showingEndRideModal) {
            EndRideModal(onComplete: {
                showingEndRideModal = false
            })
        }
    }

    
    
    private func formatTime(_ timeInterval: TimeInterval) -> String {
        let hours = Int(timeInterval) / 3600
        let minutes = Int(timeInterval.truncatingRemainder(dividingBy: 3600)) / 60
        let seconds = Int(timeInterval.truncatingRemainder(dividingBy: 60))
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
    
    private func formatCoordinates(_ coordinate: CLLocationCoordinate2D?) -> String {
        guard let coord = coordinate else { return "Unknown" }
        return String(format: "%.4f, %.4f", coord.latitude, coord.longitude)
    }
}

struct BentoStatCard: View {
    let icon: String
    let label: String
    let value: String
    let color: Color
    let isLarge: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: isLarge ? 28 : 24))
                    .foregroundColor(color)
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(isLarge ? .headline : .subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(isLarge ? .largeTitle : .title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(isLarge ? 2 : 1)
            }
            
            Spacer(minLength: 0)
        }
        .padding(isLarge ? 24 : 20)
        .frame(maxWidth: .infinity, minHeight: isLarge ? 120 : 100)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.systemGray6))
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        )
    }
}







struct LocationPermissionView: View {
    @EnvironmentObject var newLocationManager: NewLocationManager
    
    var body: some View {
        VStack(spacing: 20) {
            if !NewLocationManager.shared.hasAlwaysPermission {
                // Always permission card
                StatCard(
                    title: "Background Location Access Required",
                    value: "Please grant permission",
                    icon: "location.fill"
                )
                .padding()
                .background(Color.red)
                .cornerRadius(12)
                
                // When in use permission card (only show if we don't have it yet)
                if !NewLocationManager.shared.hasWhenInUsePermission {
                    StatCard(
                        title: "Location Permission Required",
                        value: "Grant 'When in Use' first",
                        icon: "location.fill"
                    )
                    .padding()
                    .background(Color.red)
                    .cornerRadius(12)
                    
                    Button("Request When In Use Permission") {
                        NewLocationManager.shared.requestWhenInUsePermission()
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    // We have when in use, but not always
                    StatCard(
                        title: "When In Use Permission Granted",
                        value: "Now grant 'Always' permission",
                        icon: "location.fill"
                    )
                    .padding()
                    .background(Color.yellow)
                    .cornerRadius(12)
                }
                
                // Always permission button (only show after when in use is granted)
                if NewLocationManager.shared.hasWhenInUsePermission {
                    Button("Request Always Permission") {
                        NewLocationManager.shared.requestAlwaysLocation()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding()
    }
}




import SwiftUI

struct EndRideModal: View {
    @EnvironmentObject var rideService: RideService
    @EnvironmentObject var newLocationManager: NewLocationManager
    @State private var isLoading: Bool = false
    @State private var title: String = "Crazy send"
    @State private var description: String = "I know you are watching Redbull"
    @State private var isPublic: Bool = false
    @State private var imageUris: [String] = []
    @State private var endRideModalError: String = ""
    @State private var showImagePicker: Bool = false
    @State private var errorMessage: String = ""
    @State private var showMakeNewTrail: Bool = false
    @State private var rideUploadContext: RideUploadContext?

    @State private var path = [String]()

    let onComplete: () -> Void

    init(onComplete: @escaping () -> Void) {
        self.onComplete = onComplete
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // Title input section
            VStack(alignment: .leading, spacing: 8) {
                Text("Name your ride")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Enter title", text: $title)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(8)
            
            // Description input section
            VStack(alignment: .leading, spacing: 8) {
                Text("Give it a caption")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Enter description", text: $description)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(8)
            
            // Public post toggle
            Toggle("Make this a public post", isOn: $isPublic)
                .padding(.horizontal)
            
            // Image picker button
            Button(action: {
                showImagePicker = true
            }) {
                HStack {
                    Image(systemName: "photo.on.rectangle.angled")
                    Text("Add Photos (max 5)")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
            .padding(.horizontal)
            .sheet(isPresented: $showImagePicker) {
                // Replace with your actual image picker implementation
                // Example: ImagePicker(imageUris: $imageUris, limit: 5)
                Text("Image Picker Placeholder")
            }
            
            // Display error if any
            if !endRideModalError.isEmpty {
                Text(endRideModalError)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal)
            }
            
            // Image grid
            if !imageUris.isEmpty {
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 8) {
                        ForEach(imageUris, id: \.self) { imageUri in
                            if let url = URL(string: imageUri) {
                                AsyncImage(url: url) { image in
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    ProgressView()
                                }
                                .frame(height: 100)
                                .clipped()
                                .cornerRadius(8)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
            
            Spacer()
            

            Button(isLoading ? "Saving..." : "Save") {
                Task {
                    isLoading = true
                    do {
                        try await rideService.saveAndPublishRide(
                            title: title,
                            description: description,
                            isPublic: isPublic,
                            imageUris: imageUris
                        )
                        // Success - close modal
                        isLoading = false
                        onComplete()
                    } catch RideServiceError.noTrailsDetected(let context) {
                        // No trails detected - show MakeNewTrailView
                        await MainActor.run {
                            rideUploadContext = context
                            showMakeNewTrail = true
                            isLoading = false
                        }
                    } catch {
                        await MainActor.run {
                            errorMessage = error.localizedDescription
                            isLoading = false
                        }
                    }
                }
            }
            .disabled(isLoading)
            .sheet(isPresented: $showMakeNewTrail) {
                if let context = rideUploadContext {
                    NavigationView {
                        MakeNewTrailView(context: context, onFinished: { //push the user to the feed once they have uploaded a new trail
                            path=["feed"]
                        })
                    }
                }
            }
            
            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.red)
            }
        }
        .padding(.vertical)
    }
}

// Preview
#Preview {
    EndRideModal(onComplete: {})
}
