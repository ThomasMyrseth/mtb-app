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
                                unit: UnitConverter.dynamicDistanceUnitLabel(rideService.totalDistance, system: system),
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
                    MapView()
                        .cornerRadius(16)
                        .frame(height: 300)
                        .shadow(radius: 4)
                    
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
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(AppColors.backgroundTertiary)
        .cornerRadius(12)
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
    @State private var imageUris: [String] = []
    @State private var endRideModalError: String = ""
    @State private var showMediaPicker: Bool = false
    @State private var errorMessage: String = ""
    @State private var showMakeNewTrail: Bool = false
    @State private var rideUploadContext: RideUploadContext?

    @State private var selectedMediaImage: UIImage?
    @State private var selectedMediaVideoURL: URL?
    @State private var path = [String]()
    
    @State private var showTrailReview = false
    @State private var riddenTrails: [Trail] = []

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

            // Public post toggle
            Toggle("Make this a public post", isOn: $isPublic)
                .padding(.horizontal, Spacing.lg)

            // Media picker button (images + videos, with built-in edit/crop/trim)
            Button(action: {
                showMediaPicker = true
            }) {
                HStack {
                    Image(systemName: "photo.on.rectangle.angled")
                    Text("Document the ride")
                }
                .frame(maxWidth: .infinity)
                .padding(Spacing.lg)
                .background(imageUris.count >= 5 ? AppColors.accentPrimary.opacity(0.5) : AppColors.accentPrimary)
                .foregroundColor(.white)
                .cornerRadius(Spacing.radiusSmall)
            }
            .disabled(imageUris.count >= 5)
            .padding(.horizontal, Spacing.lg)
            .sheet(isPresented: $showMediaPicker) {
                MediaPickerController(image: $selectedMediaImage, videoURL: $selectedMediaVideoURL)
            }
            .onChange(of: selectedMediaImage) { _, newImage in
                guard let image = newImage, imageUris.count < 5 else {
                    selectedMediaImage = nil
                    return
                }
                if let compressed = image.jpegData(compressionQuality: 0.8) {
                    let tempURL = FileManager.default.temporaryDirectory
                        .appendingPathComponent(UUID().uuidString + ".jpg")
                    try? compressed.write(to: tempURL)
                    imageUris.append(tempURL.absoluteString)
                }
                selectedMediaImage = nil
            }
            .onChange(of: selectedMediaVideoURL) { _, newURL in
                guard let url = newURL, imageUris.count < 5 else {
                    selectedMediaVideoURL = nil
                    return
                }
                Task {
                    let finalURL = await compressVideo(at: url) ?? url
                    await MainActor.run { imageUris.append(finalURL.absoluteString) }
                }
                selectedMediaVideoURL = nil
            }
            
            // Display error if any
            if !endRideModalError.isEmpty {
                Text(endRideModalError)
                    .font(.caption)
                    .foregroundColor(AppColors.danger)
                    .padding(.horizontal, Spacing.lg)
            }

            // Media grid
            if !imageUris.isEmpty {
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: Spacing.sm) {
                        ForEach(imageUris, id: \.self) { uri in
                            ZStack(alignment: .topTrailing) {
                                MediaThumbnailView(uri: uri)
                                    .frame(height: 100)
                                    .clipped()
                                    .cornerRadius(Spacing.radiusSmall)

                                Button {
                                    imageUris.removeAll { $0 == uri }
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.title3)
                                        .foregroundColor(.white)
                                        .shadow(radius: 2)
                                }
                                .padding(4)
                            }
                        }
                    }
                    .padding(.horizontal, Spacing.lg)
                }
            }
            
            Spacer()
            
            if !networkMonitor.isConnected {
                Text("You are offline. Your ride will be saved locally and can be uploaded later.")
                    .font(.caption)
                    .foregroundColor(AppColors.warning)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Spacing.lg)
            }

            Button(isLoading ? "Saving..." : "Save") {
                Task {
                    isLoading = true
                    do {
                        let uploadedTrails = try await rideService.saveAndPublishRide(
                            title: title,
                            description: description,
                            isPublic: isPublic,
                            imageUris: imageUris
                        )
                        // Success - determine next step
                        await MainActor.run {
                            isLoading = false
                            if uploadedTrails.isEmpty {
                                onComplete()
                            } else {
                                self.riddenTrails = uploadedTrails
                                self.showTrailReview = true
                            }
                        }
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
                        MakeNewTrailView(context: context, onFinished: {
                            // Close the MakeNewTrail sheet and then close EndRideModal
                            showMakeNewTrail = false
                            onComplete()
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
        .padding(.vertical, Spacing.lg)
        .fullScreenCover(isPresented: $showTrailReview) {
            PostRideTrailReviewView(trails: riddenTrails) {
                onComplete()
            }
        }
    }

    private func compressVideo(at sourceURL: URL) async -> URL? {
        let asset = AVAsset(url: sourceURL)
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + ".mp4")

        guard let exportSession = AVAssetExportSession(
            asset: asset,
            presetName: AVAssetExportPresetMediumQuality
        ) else { return nil }

        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mp4
        exportSession.shouldOptimizeForNetworkUse = true

        return await withCheckedContinuation { continuation in
            exportSession.exportAsynchronously {
                continuation.resume(returning: exportSession.status == .completed ? outputURL : nil)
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

struct MediaPickerController: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Binding var videoURL: URL?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        picker.sourceType = .photoLibrary
        picker.mediaTypes = ["public.image", "public.movie"]
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: MediaPickerController

        init(_ parent: MediaPickerController) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.image = editedImage
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.image = originalImage
            } else if let mediaURL = info[.mediaURL] as? URL {
                // Copy immediately — the source temp file may be cleaned up after dismiss
                let destURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString + ".mov")
                try? FileManager.default.copyItem(at: mediaURL, to: destURL)
                parent.videoURL = destURL
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

struct MediaThumbnailView: View {
    let uri: String

    private var url: URL? {
        uri.hasPrefix("file://") ? URL(string: uri) : URL(fileURLWithPath: uri)
    }

    private var isVideo: Bool {
        let lower = uri.lowercased()
        return lower.hasSuffix(".mov") || lower.hasSuffix(".mp4") || lower.hasSuffix(".m4v")
    }

    var body: some View {
        if let url {
            if isVideo {
                VideoThumbnailView(url: url)
            } else {
                AsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    ProgressView()
                }
            }
        }
    }
}

struct VideoThumbnailView: View {
    let url: URL
    @State private var thumbnail: UIImage?

    var body: some View {
        ZStack {
            if let thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Color(.systemGray5)
            }
            Image(systemName: "play.circle.fill")
                .font(.title2)
                .foregroundColor(.white)
                .shadow(radius: 2)
        }
        .onAppear {
            Task {
                let asset = AVAsset(url: url)
                let generator = AVAssetImageGenerator(asset: asset)
                generator.appliesPreferredTrackTransform = true
                let time = CMTime(seconds: 0, preferredTimescale: 1)
                if let cgImage = try? await generator.image(at: time).image {
                    thumbnail = UIImage(cgImage: cgImage)
                }
            }
        }
    }
}
