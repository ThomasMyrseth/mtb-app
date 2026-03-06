//
//  makeNewTrail.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 28/10/2025.
//
import SwiftUI

struct MakeNewTrailView: View {
    let context: RideUploadContext
    let onFinished: () -> Void
    @State private var isPublic: Bool = false
    @State private var isUploading: Bool = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        VStack(spacing: 20) {
            Text("You are in uncharted territory!")
                .font(.largeTitle)
                .bold()
                .multilineTextAlignment(.center)

            Text("We see that you are on an unmapped trail. Would you like to map it and make it public?")
                .multilineTextAlignment(.center)
                .padding(.horizontal)


                NavigationLink(destination: MakeNewTrailPublicView(context: context, onFinished: onFinished)) {
                    Text("Yes, let's map it!")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppColors.accentPrimary)
                        .cornerRadius(Spacing.radiusMedium)
                }.padding(.horizontal)

            Button(action: {
                Task {
                    isUploading = true
                    await uploadRideWithoutTrail(context: context)

                    // Dismiss all sheets to return to feed
                    await MainActor.run {
                        isUploading = false
                        onFinished()
                    }
                }
            }) {
                if isUploading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else {
                    Text("No, its a secret spot")
                }
            }
            .disabled(isUploading)
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(isUploading ? Color.gray.opacity(0.5) : Color.gray)
            .cornerRadius(10)
            .padding(.horizontal)
        }
        .padding()
        .navigationTitle("New Trail Detected")
            .navigationBarTitleDisplayMode(.inline)    }
}


struct MakeNewTrailPublicView: View {
    let context: RideUploadContext
    let onFinished: () -> Void

    @State private var trailName: String = ""
    @State private var trailDescription: String = ""
    @State private var difficulty: TrailDifficulty = .intermediate
    @State private var style: TrailStyle = .trail
    @State private var isUploading: Bool = false
    @State private var showError: Bool = false
    @State private var errorMessage: String = ""
    @State private var showTrailReview: Bool = false
    @State private var uploadedTrails: [Trail] = []

    @Environment(\.dismiss) private var dismiss
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Tell us all about it!")
                .font(.largeTitle)
                .bold()
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)

            Form {
                Section(header: Text("Trail Details")) {
                    TextField("Trail name (e.g. Whistler Blue Line)", text: $trailName)

                    TextField("Description", text: $trailDescription, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section(header: Text("Difficulty & Style")) {
                    Picker("Difficulty", selection: $difficulty) {
                        ForEach(TrailDifficulty.allCases.filter { $0 != .unknown }, id: \.self) { level in
                            Text(level.displayName).tag(level)
                        }
                    }

                    Picker("Style", selection: $style) {
                        ForEach(TrailStyle.allCases.filter { $0 != .unknown }, id: \.self) { s in
                            Text(s.displayName).tag(s)
                        }
                    }
                }

                Section(header: Text("Ride Summary")) {
                    HStack {
                        Text("Distance:")
                        Spacer()
                        Text(String(format: "%.2f km", context.totalDistance / 1000))
                    }
                    HStack {
                        Text("Photos:")
                        Spacer()
                        Text("\(context.imageUris.count)")
                    }
                }
            }

            Button(action: {
                Task {
                    await uploadTrailAndRide(onFinished: onFinished)
                }
            }) {
                if isUploading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Create Trail & Upload Ride")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding()
            .background(trailName.isEmpty ? Color.gray : AppColors.accentPrimary)
            .cornerRadius(Spacing.radiusMedium)
            .disabled(trailName.isEmpty || isUploading)
            .padding(.horizontal)
        }
        .navigationTitle("New Trail")
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .fullScreenCover(isPresented: $showTrailReview) {
            PostRideTrailReviewView(trails: uploadedTrails) {
                onFinished()
            }
        }
    }

    private func uploadTrailAndRide(onFinished : () -> Void) async {
        isUploading = true

        do {
            // Create trail coordinates from rideData
            let coordinates = context.rideData.map { [$0.longitude, $0.latitude] }

            let post = try await uploadRideAndNewTrail(
                trailName: trailName,
                trailDescription: trailDescription,
                difficulty: difficulty,
                style: style,
                coordinates: coordinates,
                context: context
            )

            print("✅ Successfully created trail and uploaded ride")

            // Wait for completion and show review screen
            await MainActor.run {
                isUploading = false
                if post.trails.isEmpty {
                    onFinished()
                } else {
                    self.uploadedTrails = post.trails
                    self.showTrailReview = true
                }
            }
            
            //clear caches to display the new trail
            CacheManager.invalidateAllCaches()

        } catch {
            print("❌ Error uploading trail and ride: \(error)")
            await MainActor.run {
                errorMessage = error.localizedDescription
                showError = true
                isUploading = false
            }
        }
    }
}

// MARK: - Upload Functions

func uploadRideAndNewTrail(
    trailName: String,
    trailDescription: String,
    difficulty: TrailDifficulty,
    style: TrailStyle,
    coordinates: [[Double]],
    context: RideUploadContext
) async throws -> Post {

    // Create a new trail object
    let newTrail = Trail(
        description: trailDescription,
        difficulty: difficulty.rawValue,
        distanceFromStart: 0.0,
        name: trailName,
        style: style.rawValue,
        coordinates: coordinates
    )

    // Upload ride with the new trail
    let post = try await APIService.shared.uploadRideWithNewTrail(
        title: context.title,
        description: context.description,
        isPublic: context.isPublic,
        imageUris: context.imageUris,
        ride: context.ride,
        rideData: context.rideData,
        newTrail: newTrail,
        totalDistance: context.totalDistance,
        topSpeed: context.topSpeed
    )
    
    try? await RideService.shared.markRideAsSynced(ride: context.ride)
    return post
}

func uploadRideWithoutTrail(context: RideUploadContext) async {
    do {
        _ = try await APIService.shared.uploadRide(
            title: context.title,
            description: context.description,
            isPublic: context.isPublic,
            imageUris: context.imageUris,
            ride: context.ride,
            rideData: context.rideData,
            totalDistance: context.totalDistance,
            topSpeed: context.topSpeed,
            dontAskToUploadNewTrail: true
        )
        
        try? await RideService.shared.markRideAsSynced(ride: context.ride)
        
        //clear cache
        CacheManager.invalidateAllCaches()
        print("✅ Ride uploaded without trail")
    } catch {
        print("❌ Error uploading ride without trail: \(error)")
    }
}
