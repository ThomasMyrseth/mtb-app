import SwiftUI

struct EndRideView: View {
    let ride: Ride
    @EnvironmentObject var rideService: RideService
    @Environment(\.dismiss) private var dismiss

    @State private var rideTitle: String
    @State private var rideDescription = ""
    @State private var isPublic = true
    @State private var loadedImages: [UIImage] = []
    @State private var loadedVideoURLs: [URL] = []
    @State private var isProcessing = false
    
    @State private var showTrailReview = false
    @State private var riddenTrails: [Trail] = []
    
    @State private var pendingRideUploadContext: RideUploadContext?
    @State private var showMakeNewTrail = false
    @State private var newTrailFlowFinished = false
    @State private var trailReviewFlowFinished = false
    
    
    var isPendingUpload: Bool = false

    init(ride: Ride, isPendingUpload: Bool = false) {
        self.ride = ride
        self.isPendingUpload = isPendingUpload
        self._rideTitle = State(initialValue: ride.title)
        self._rideDescription = State(initialValue: ride.description ?? "")
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Spacing.xxl) {
                    // Ride Summary Card
                    RideSummaryCard(ride: ride)

                    // Ride Details Form
                    VStack(alignment: .leading, spacing: Spacing.lg) {
                        Text("Ride Details")
                            .font(.title2)
                            .fontWeight(.bold)

                        VStack(alignment: .leading, spacing: Spacing.sm) {
                            Text("Title")
                                .font(.headline)

                            TextField("Ride title", text: $rideTitle)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }

                        VStack(alignment: .leading, spacing: Spacing.sm) {
                            Text("Description")
                                .font(.headline)

                            TextField("Describe your ride...", text: $rideDescription, axis: .vertical)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .lineLimit(3...6)
                        }

                        // Photo Selection
                        VStack(alignment: .leading, spacing: Spacing.sm) {
                            Text("Photos")
                                .font(.headline)

                            ImagePickerView(images: $loadedImages, videoURLs: $loadedVideoURLs, maxCount: 10)
                        }

                        // Visibility Toggle
                        Toggle("Share publicly", isOn: $isPublic)
                            .font(.headline)
                    }
                    .padding(Spacing.lg)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(Spacing.radiusMedium)

                    // Action Buttons
                    VStack(spacing: Spacing.md) {
                        Button(action: saveRide) {
                            HStack {
                                if isProcessing {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.8)
                                } else {
                                    Text("Save Ride")
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(Spacing.lg)
                            .background(AppColors.accentPrimary)
                            .foregroundColor(.white)
                            .cornerRadius(Spacing.radiusMedium)
                        }
                        .disabled(isProcessing || rideTitle.isEmpty)

                        Button("Discard Ride") {
                            discardRide()
                        }
                        .foregroundColor(.red)
                    }
                }
                .padding(Spacing.lg)
            }
            .navigationTitle("Complete Ride")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden()
        }
        .sheet(isPresented: $showMakeNewTrail, onDismiss: {
            if newTrailFlowFinished {
                dismiss()
            }
        }) {
            if let context = pendingRideUploadContext {
                NavigationView {
                    MakeNewTrailView(context: context, onFinished: {
                        // Mark as finished, then close the sheet — onDismiss will dismiss EndRideView
                        newTrailFlowFinished = true
                        showMakeNewTrail = false
                    })
                }
            }
        }
        .sheet(isPresented: $showTrailReview, onDismiss: {
            if trailReviewFlowFinished {
                dismiss()
            }
        }) {
            if !riddenTrails.isEmpty {
                PostRideTrailReviewView(trails: riddenTrails, preloadedImages: loadedImages, preloadedVideoURLs: loadedVideoURLs) {
                    // Mark as finished, then close the sheet — onDismiss will dismiss EndRideView
                    trailReviewFlowFinished = true
                    showTrailReview = false
                }
            } else {
                ProgressView("Loading trails...")
            }
        }
    }

    private func saveRide() {
        isProcessing = true

        Task {
            do {
                // Convert loaded images to temporary file URIs
               var imageUris: [String] = []
               
               for (_, image) in loadedImages.enumerated() {
                   if let jpegData = image.jpegData(compressionQuality: 0.8) {
                       let tempURL = FileManager.default.temporaryDirectory
                           .appendingPathComponent(UUID().uuidString)
                           .appendingPathExtension("jpg")
                       
                       try jpegData.write(to: tempURL)
                       imageUris.append(tempURL.path)
                   }
               }

                let uploadedRides = try await rideService.saveAndPublishRide(
                    rideToPublish: isPendingUpload ? ride : nil,
                    title: rideTitle.isEmpty ? "My ride" : rideTitle,
                    description: rideDescription.isEmpty ? "Had an amazing time on the trails" : rideDescription,
                    isPublic: isPublic,
                    imageUris: imageUris
                )
                await MainActor.run {
                    self.isProcessing = false
                    self.riddenTrails = uploadedRides
                    
                    if !uploadedRides.isEmpty {
                        self.showTrailReview = true
                    } else {
                        // If no trails were detected but we succeeded, just finish
                        dismiss()
                    }
                }
            }
            catch let error as RideServiceError {
                await MainActor.run {
                    self.isProcessing = false
                    
                    switch error {
                        case .noTrailsDetected(let context):
                            self.pendingRideUploadContext = context
                            self.showMakeNewTrail = true
                        default:
                            print("❌ Failed to save ride: \(error)")
                    }
                }
            }
            catch {
                await MainActor.run {
                    self.isProcessing = false
                }
                print("❌ Failed to save ride: \(error)")
            }
        }
    }

    private func discardRide() {
        // Show confirmation alert and discard ride
        dismiss()
    }

}

struct RideSummaryCard: View {
    let ride: Ride
    @EnvironmentObject var rideService: RideService

    var body: some View {
        VStack(spacing: Spacing.lg) {
            Text("🎉 Ride Complete!")
                .font(.title2)
                .fontWeight(.bold)

            HStack(spacing: Spacing.xl) {
                if ride.isBikeparkMode == true {
                    SummaryStatView(
                        icon: "arrow.triangle.2.circlepath",
                        label: "Laps",
                        value: "\(ride.laps ?? 1)"
                    )
                    SummaryStatView(
                        icon: "arrow.down.right.circle",
                        label: "Ridetime",
                        value: rideService.formatTime(ride.timeRidingDown ?? 0)
                    )
                    SummaryStatView(
                        icon: "arrow.up.right.circle",
                        label: "Lifttime",
                        value: rideService.formatTime(ride.timeRidingUp ?? 0)
                    )
                } else {
                    SummaryStatView(
                        icon: "location",
                        label: "Distance",
                        value: ride.formattedDistance
                    )

                    SummaryStatView(
                        icon: "clock",
                        label: "Time",
                        value: ride.formattedDuration
                    )

                    SummaryStatView(
                        icon: "speedometer",
                        label: "Avg Speed",
                        value: ride.formattedAverageSpeed
                    )
                }
            }
            
            if ride.formattedAirtime != nil || ride.formattedAverageHeartRate != nil || ride.formattedActiveEnergy != nil {
                HStack(spacing: Spacing.xl) {
                    if let airtime = ride.formattedAirtime {
                        SummaryStatView(icon: "airplane.departure", label: "Airtime", value: airtime)
                    }
                    if let hr = ride.formattedAverageHeartRate {
                        SummaryStatView(icon: "heart.fill", label: "Avg HR", value: hr)
                    }
                    if let energy = ride.formattedActiveEnergy {
                        SummaryStatView(icon: "flame.fill", label: "Calories", value: energy)
                    }
                    if ride.isBikeparkMode == true, let stillTime = ride.stillTime {
                        SummaryStatView(icon: "hourglass", label: "Line time", value: rideService.formatTime(stillTime))
                    }
                }
            }

            if let topSpeed = ride.topSpeed, topSpeed > 0 {
                HStack {
                    Image(systemName: "bolt")
                        .foregroundColor(.orange)
                    Text("Max Speed: \(ride.formattedTopSpeed)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
            }
        }
        .padding(Spacing.lg)
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusLarge)
        .shadow(color: .black.opacity(Spacing.shadowOpacity), radius: Spacing.shadowRadius, x: 0, y: Spacing.shadowY)
    }
}

struct SummaryStatView: View {
    let icon: String
    let label: String
    let value: String

    private var iconColor: Color {
        switch icon {
        case "location", "location.fill": return AppColors.iconDistance
        case "clock", "clock.fill": return AppColors.iconClock
        case "speedometer", "gauge.with.needle.fill": return AppColors.iconSpeed
        case "heart.fill", "flame.fill": return .red
        case "airplane.departure": return .indigo
        case "arrow.triangle.2.circlepath", "arrow.down.right.circle", "arrow.up.right.circle": return AppColors.accentPrimary
        case "hourglass": return .blue
        default: return AppColors.accentPrimary
        }
    }

    var body: some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(iconColor)
                .frame(width: 44, height: 44)
                .background(iconColor.opacity(0.15))
                .clipShape(Circle())

            VStack(spacing: Spacing.xxs) {
                Text(value)
                    .font(.headline)
                    .fontWeight(.bold)

                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.sm)
        .background(iconColor.opacity(0.08))
        .cornerRadius(Spacing.radiusMedium)
    }
}

#Preview {
    EndRideView(ride: Ride.sample)
        .environmentObject(RideService.shared)
}
