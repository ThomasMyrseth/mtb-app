import SwiftUI
import UIKit
import CoreLocation
import PhotosUI
import AVFoundation

struct RecordView: View {
    @EnvironmentObject var rideService: RideService
    @EnvironmentObject var newLocationManager: NewLocationManager
    @EnvironmentObject var networkMonitor: NetworkMonitor
    @State private var showingRideComplete = false
    @State private var showingPermissionAlert = false
    
    var body: some View {
        VStack(spacing: Spacing.xl) {
            if !networkMonitor.isConnected {
                Text("No Internet Connection - Recording works offline")
                    .font(.caption)
                    .foregroundColor(.white)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 16)
                    .background(AppColors.danger)
                    .cornerRadius(8)
                    .padding(.top, Spacing.sm)
            }

            LocationPermissionView()

            //add startRideView
            if (newLocationManager.hasAlwaysPermission) {
                ManageRideView()
            }
        }
        .padding(Spacing.lg)
    }
}



struct ManageRideView: View {
    @EnvironmentObject var newLocationManager: NewLocationManager
    @EnvironmentObject var rideService: RideService
    @State private var isStarting = false
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isBikeparkMode = false
    @State private var isPulsing = false
    @State private var colorPulse = false
    @State private var recordingDotPulsing = false
    @State private var recordingDotColorPulse = false
    @State private var showingEndRideModal = false
    @State private var showingDiscardAlert = false
    @AppStorage("unitSystem") private var unitSystem: String = UnitSystem.metric.rawValue
    
    var body: some View {
        VStack(spacing: Spacing.xl) {
            if rideService.isRecording {
                // Recording UI with Bento Grid Layout
                VStack(spacing: Spacing.md) {
                    // Header & Recording Status
                    HStack {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(AppColors.danger)
                                .frame(width: 8, height: 8)
                                .scaleEffect(recordingDotPulsing ? 1.5 : 1.0)
                                .opacity(recordingDotColorPulse ? 0.5 : 1.0)
                                .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: recordingDotPulsing)
                                .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: recordingDotColorPulse)
                            Text("RECORDING")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(AppColors.danger)
                        }
                        Spacer()
                        Text(formatTime(RideService.shared.elapsedTime))
                            .font(.title2)
                            .fontWeight(.bold)
                            .monospacedDigit()
                    }
                    .onAppear {
                        recordingDotPulsing = true
                        recordingDotColorPulse = true
                    }
                    
                    // Bento Grid: Large Compass + Stats
                    HStack(spacing: Spacing.md) {
                        // Large Compass Card (Left side, takes ~40% width)
                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(AppColors.backgroundTertiary)
                            
                            VStack(spacing: 8) {
                                Text("Heading")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.secondary)
                                
                                // Large Compass
                                CompassView(size: 100)
                                
                                Text("\(Int(newLocationManager.currentHeading?.magneticHeading ?? 0))°")
                                    .font(.title3)
                                    .fontWeight(.bold)
                                    .monospacedDigit()
                            }
                            .padding()
                        }
                        .frame(maxWidth: .infinity)
                        
                        // Stats Grid (Right side, takes ~60% width)
                        VStack(spacing: Spacing.md) {
                            let system = UnitSystem(rawValue: unitSystem) ?? .metric
                            CompactStatBox(
                                label: "Distance",
                                value: String(format: "%.2f", UnitConverter.distanceValue(rideService.totalDistance, system: system)),
                                unit: UnitConverter.dynamicDistanceUnitLabel(rideService.totalDistance, system: system, useKmOrMile: true),
                                icon: "location.fill",
                                color: AppColors.iconDistance
                            )
                            
                            if isBikeparkMode {
                                CompactStatBox(
                                    label: "Laps",
                                    value: "\(rideService.lapCount)",
                                    unit: "",
                                    icon: "arrow.triangle.2.circlepath",
                                    color: AppColors.accentPrimary
                                )
                            }
                            
                            CompactStatBox(
                                label: "Speed",
                                value: String(format: "%.1f", UnitConverter.speedValue(newLocationManager.currentLocation?.speed ?? 0, system: system)),
                                unit: UnitConverter.speedUnitLabel(system: system),
                                icon: "speedometer",
                                color: AppColors.iconSpeed
                            )
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .frame(height: 180)
                    
                    Spacer()
                    
                    // Map View (Bottom Half)
                    if !showingEndRideModal {
                        MapView()
                            .cornerRadius(16)
                            .frame(height: 300)
                            .shadow(radius: 4)
                    }
                    
                    // Control buttons (Always visible at bottom)
                    HStack(spacing: Spacing.xl) {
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
                        .warningStyle()

                        Button("End") {
                            Task {
                                do {
                                    try await rideService.endRide()
                                    showingEndRideModal = true
                                } catch {
                                    print("Error ending ride: \(error)")
                                    errorMessage = error.localizedDescription
                                    showingError = true
                                }
                            }
                        }
                        .disabled(isStarting)
                        .primaryStyle(isDestructive: true)
                    }

                    Button("Discard ride") {
                        showingDiscardAlert = true
                    }
                    .font(.subheadline)
                    .foregroundColor(AppColors.danger)
                }
            } else if newLocationManager.hasAlwaysPermission {
                // Show big green start button
                VStack(spacing: Spacing.xl) {
                    Spacer()

                    Button(action: {
                        Task {
                            isStarting = true
                            do {
                                if (rideService.currentRide?.status == .paused) {
                                    try await rideService.resumeRide()
                                } else {
                                    try await rideService.startNewRide(isBikeparkMode: isBikeparkMode)
                                }
                            } catch {
                                errorMessage = error.localizedDescription
                                showingError = true
                            }
                            isStarting = false
                        }
                    }) {
                        VStack(spacing: Spacing.md) {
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
                                .fill(isStarting ? Color.gray : (colorPulse ? AppColors.accentPrimary.opacity(0.7) : AppColors.accentPrimary))
                                .shadow(color: AppColors.accentPrimary.opacity(0.5), radius: 20, x: 0, y: 0) // Neon Glow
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

                    if rideService.currentRide?.status == .paused {
                        Button("Discard ride") {
                            showingDiscardAlert = true
                        }
                        .font(.subheadline)
                        .foregroundColor(AppColors.danger)
                        .padding(.top, Spacing.sm)
                    }

                    if rideService.currentRide?.status != .paused {
                        Toggle(isOn: $isBikeparkMode) {
                            Text("Bikepark Mode")
                                .font(.headline)
                        }
                        .toggleStyle(SwitchToggleStyle(tint: AppColors.accentPrimary))
                        .padding(.horizontal, 40)
                        .padding(.top, Spacing.md)
                    }
                    
                    Spacer()
                }
            }
        }
        .alert("Discard Ride?", isPresented: $showingDiscardAlert) {
            Button("Discard", role: .destructive) {
                Task { try? await rideService.discardRide() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete the current ride.")
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
        .fullScreenCover(isPresented: $showingEndRideModal) {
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
}

struct CompactStatBox: View {
    let label: String
    let value: String
    let unit: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(value)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                        .monospacedDigit()
                    
                    Text(unit)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
        }
        .padding(.vertical, Spacing.sm)
        .padding(.horizontal, Spacing.md)
        .background(color.opacity(0.12))
        .cornerRadius(Spacing.radiusLarge)
        .shadow(color: color.opacity(0.15), radius: 6, x: 0, y: 2)
    }
}







struct LocationPermissionView: View {
    @EnvironmentObject var newLocationManager: NewLocationManager
    
    var body: some View {
        VStack(spacing: Spacing.xl) {
            if !NewLocationManager.shared.hasAlwaysPermission {
                // Always permission card
                StatCard(
                    title: "Background Location Access Required",
                    value: "Please grant permission",
                    icon: "location.fill"
                )
                .padding(Spacing.lg)
                .background(AppColors.danger)
                .cornerRadius(Spacing.radiusMedium)

                // When in use permission card (only show if we don't have it yet)
                if !NewLocationManager.shared.hasWhenInUsePermission {
                    StatCard(
                        title: "Location Permission Required",
                        value: "Grant 'When in Use' first",
                        icon: "location.fill"
                    )
                    .padding(Spacing.lg)
                    .background(AppColors.danger)
                    .cornerRadius(Spacing.radiusMedium)

                    Button("Continue") {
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
                    .padding(Spacing.lg)
                    .background(AppColors.warning)
                    .cornerRadius(Spacing.radiusMedium)
                }

                // Always permission button (only show after when in use is granted)
                if NewLocationManager.shared.hasWhenInUsePermission {
                    Button("Continue") {
                        NewLocationManager.shared.requestAlwaysLocation()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(Spacing.lg)
    }
}




import SwiftUI

struct EndRideModal: View {
    @EnvironmentObject var rideService: RideService
    @EnvironmentObject var newLocationManager: NewLocationManager
    @EnvironmentObject var networkMonitor: NetworkMonitor
    @State private var isLoading: Bool = false
    @State private var title: String = "Crazy send"
    @State private var description: String = "I know you are watching Redbull"
    @State private var isPublic: Bool = true
    @State private var loadedImages: [UIImage] = []
    @State private var loadedVideoURLs: [URL] = []
    @State private var errorMessage: String = ""
    @State private var myBikes: [Gear] = []
    @State private var selectedBikeId: UUID? = nil

    let onComplete: () -> Void

    init(onComplete: @escaping () -> Void) {
        self.onComplete = onComplete
    }
    
    var body: some View {
        VStack(spacing: Spacing.lg) {
            // Title input section
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Name your ride")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Enter title", text: $title)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            .padding(Spacing.lg)
            .background(Color(.systemGray6))
            .cornerRadius(Spacing.radiusSmall)

            // Description input section
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Give it a caption")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Enter description", text: $description)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            .padding(Spacing.lg)
            .background(Color(.systemGray6))
            .cornerRadius(Spacing.radiusSmall)

            // Bike Used
            if !myBikes.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text("Bike Used")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, Spacing.lg)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Spacing.sm) {
                            ForEach(myBikes) { bike in
                                Button {
                                    selectedBikeId = bike.id
                                } label: {
                                    Text(bike.name)
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 8)
                                        .background(selectedBikeId == bike.id ? AppColors.accentPrimary : Color.clear)
                                        .foregroundColor(selectedBikeId == bike.id ? .white : .primary)
                                        .clipShape(Capsule())
                                        .overlay(Capsule().stroke(selectedBikeId == bike.id ? AppColors.accentPrimary : Color.secondary.opacity(0.35), lineWidth: 1))
                                }
                            }
                        }
                        .padding(.horizontal, Spacing.lg)
                    }
                }
            }

            // Public post toggle
            Toggle("Make this a public post", isOn: $isPublic)
                .padding(.horizontal, Spacing.lg)

            // Media picker (images + videos)
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Document the ride")
                    .font(.caption)
                    .foregroundColor(.secondary)
                ImagePickerView(images: $loadedImages, videoURLs: $loadedVideoURLs)
            }
            .padding(.horizontal, Spacing.lg)
            Spacer()
            if !networkMonitor.isConnected {
                Text("You are offline. Your ride will be saved locally and can be uploaded later.")
                    .font(.caption)
                    .foregroundColor(AppColors.warning)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Spacing.lg)
            }

            Button(isLoading ? "Saving... (this might take a minute)" : "Save") {
                Task {
                    isLoading = true
                    var imageUris: [String] = []
                    for image in loadedImages {
                        if let data = image.jpegData(compressionQuality: 0.8) {
                            let url = FileManager.default.temporaryDirectory
                                .appendingPathComponent(UUID().uuidString)
                                .appendingPathExtension("jpg")
                            try? data.write(to: url)
                            imageUris.append(url.path)
                        }
                    }
                    for url in loadedVideoURLs {
                        imageUris.append(url.path)
                    }
                    do {
                        let selectedBike = myBikes.first { $0.id == selectedBikeId }
                        try await rideService.saveAndPublishRide(
                            title: title,
                            description: description,
                            isPublic: isPublic,
                            imageUris: imageUris,
                            bikeId: selectedBike?.id,
                            bikeName: selectedBike?.name
                        )
                        onComplete()
                    } catch {
                        await MainActor.run {
                            errorMessage = error.localizedDescription
                            isLoading = false
                        }
                    }
                }
            }
            .disabled(isLoading)

            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.red)
            }
        }
        .padding(.vertical, Spacing.lg)
        .task {
            if let all = try? await APIService.shared.fetchMyGear() {
                myBikes = all.filter { $0.type == "bikes" }
                selectedBikeId = myBikes.first?.id
            }
        }
    }

}

// Preview
#Preview {
    EndRideModal(onComplete: {})
}



import SwiftUI
import UIKit

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Binding var allowEditing :Bool
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.allowsEditing = allowEditing
        picker.sourceType = .photoLibrary
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]
        ) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.image = editedImage
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.image = originalImage
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
