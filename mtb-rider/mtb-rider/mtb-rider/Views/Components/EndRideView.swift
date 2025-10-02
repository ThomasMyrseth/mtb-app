import SwiftUI
import PhotosUI

struct EndRideView: View {
    let ride: Ride
    @EnvironmentObject var rideService: RideService
    @Environment(\.dismiss) private var dismiss

    @State private var rideTitle: String
    @State private var rideDescription = ""
    @State private var isPublic = false
    @State private var selectedImages: [PhotosPickerItem] = []
    @State private var loadedImages: [UIImage] = []
    @State private var isProcessing = false

    init(ride: Ride) {
        self.ride = ride
        self._rideTitle = State(initialValue: ride.title)
        self._rideDescription = State(initialValue: ride.description ?? "")
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Ride Summary Card
                    RideSummaryCard(ride: ride)

                    // Ride Details Form
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Ride Details")
                            .font(.title2)
                            .fontWeight(.bold)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Title")
                                .font(.headline)

                            TextField("Ride title", text: $rideTitle)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Description")
                                .font(.headline)

                            TextField("Describe your ride...", text: $rideDescription, axis: .vertical)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .lineLimit(3...6)
                        }

                        // Photo Selection
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Photos")
                                .font(.headline)

                            PhotosPicker(
                                selection: $selectedImages,
                                maxSelectionCount: 10,
                                matching: .images
                            ) {
                                Label("Add Photos", systemImage: "photo.badge.plus")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color(.secondarySystemBackground))
                                    .cornerRadius(10)
                            }

                            if !loadedImages.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(Array(loadedImages.enumerated()), id: \.offset) { index, image in
                                            Image(uiImage: image)
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                                .frame(width: 80, height: 80)
                                                .clipped()
                                                .cornerRadius(8)
                                                .overlay(
                                                    Button(action: { removeImage(at: index) }) {
                                                        Image(systemName: "xmark.circle.fill")
                                                            .foregroundColor(.white)
                                                            .background(Color.black.opacity(0.6))
                                                            .clipShape(Circle())
                                                    }
                                                    .padding(4),
                                                    alignment: .topTrailing
                                                )
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }
                        }

                        // Visibility Toggle
                        Toggle("Share publicly", isOn: $isPublic)
                            .font(.headline)
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)

                    // Action Buttons
                    VStack(spacing: 12) {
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
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                        }
                        .disabled(isProcessing || rideTitle.isEmpty)

                        Button("Discard Ride") {
                            discardRide()
                        }
                        .foregroundColor(.red)
                    }
                }
                .padding()
            }
            .navigationTitle("Complete Ride")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden()
            .onChange(of: selectedImages) { _, newItems in
                loadImages(from: newItems)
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

                try await rideService.saveAndPublishRide(
                    title: rideTitle.isEmpty ? "My ride" : rideTitle,
                    description: rideDescription.isEmpty ? "Had an amazing time on the trails" : rideDescription,
                    isPublic: isPublic,
                    imageUris: imageUris,
                )

                await MainActor.run {
                    dismiss()
                }
            } catch {
                print("❌ Failed to save ride: \(error)")
                isProcessing = false
            }
        }
    }

    private func discardRide() {
        // Show confirmation alert and discard ride
        dismiss()
    }

    private func loadImages(from items: [PhotosPickerItem]) {
        Task {
            var images: [UIImage] = []

            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    images.append(image)
                }
            }

            await MainActor.run {
                self.loadedImages = images
            }
        }
    }

    private func removeImage(at index: Int) {
        loadedImages.remove(at: index)
        selectedImages.remove(at: index)
    }
}

struct RideSummaryCard: View {
    let ride: Ride
    @EnvironmentObject var rideService: RideService

    var body: some View {
        VStack(spacing: 16) {
            Text("🎉 Ride Complete!")
                .font(.title2)
                .fontWeight(.bold)

            HStack(spacing: 20) {
                SummaryStatView(
                    icon: "location",
                    label: "Distance",
                    value: rideService.formatDistance(rideService.totalDistance)
                )

                SummaryStatView(
                    icon: "clock",
                    label: "Time",
                    value: rideService.formatTime(rideService.elapsedTime)
                )

                SummaryStatView(
                    icon: "speedometer",
                    label: "Avg Speed",
                    value: rideService.formatSpeed(rideService.averageSpeed)
                )
            }

            if rideService.maxSpeed > 0 {
                HStack {
                    Image(systemName: "bolt")
                        .foregroundColor(.orange)
                    Text("Max Speed: \(rideService.formatSpeed(rideService.maxSpeed))")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct SummaryStatView: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)

            VStack(spacing: 2) {
                Text(value)
                    .font(.headline)
                    .fontWeight(.bold)

                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    EndRideView(ride: Ride.sample)
        .environmentObject(RideService.shared)
}
