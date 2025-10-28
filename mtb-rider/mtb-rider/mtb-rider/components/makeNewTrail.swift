//
//  makeNewTrail.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 28/10/2025.
//
import SwiftUI

struct MakeNewTrailView: View {
    let context: RideUploadContext
    @State private var isPublic: Bool = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("You are in uncharted territory!")
                .font(.largeTitle)
                .bold()
                .multilineTextAlignment(.center)

            Text("We see that you are on an unmapped trail. Would you like to map it and make it public?")
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Toggle("Make trail public", isOn: $isPublic)
                .padding()

            if isPublic {
                NavigationLink(destination: MakeNewTrailPublicView(context: context)) {
                    Text("Yes, let's map it!")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(10)
                }
                .padding(.horizontal)
            }

            Button("No, keep it private") {
                Task {
                    await uploadRideWithoutTrail(context: context)
                    dismiss()
                }
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.gray)
            .cornerRadius(10)
            .padding(.horizontal)
        }
        .padding()
        .navigationTitle("New Trail Detected")
    }
}

struct MakeNewTrailPublicView: View {
    let context: RideUploadContext

    @State private var trailName: String = ""
    @State private var trailDescription: String = ""
    @State private var difficulty: TrailDifficulty = .intermediate
    @State private var style: TrailStyle = .trail
    @State private var isUploading: Bool = false
    @State private var showError: Bool = false
    @State private var errorMessage: String = ""

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Give us info on the trail you rode!")
                .font(.largeTitle)
                .bold()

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
                        Text("Top Speed:")
                        Spacer()
                        Text(String(format: "%.1f km/h", context.topSpeed))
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
                    await uploadTrailAndRide()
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
            .background(trailName.isEmpty ? Color.gray : Color.blue)
            .cornerRadius(10)
            .disabled(trailName.isEmpty || isUploading)
            .padding(.horizontal)
        }
        .navigationTitle("New Trail")
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }

    private func uploadTrailAndRide() async {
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

            print("✅ Successfully created trail and uploaded ride: \(post)")

            // Dismiss both views to return to main screen
            await MainActor.run {
                dismiss()
            }

        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                showError = true
                isUploading = false
            }
        }
    }
}

// MARK: - Upload Functions

func uploadRideWithoutTrail(context: RideUploadContext) async {
    do {
        // Upload ride without trail association
        // This would need a new backend endpoint or modify existing to accept empty trails
        print("⚠️ Uploading ride without trail - Feature not yet implemented")
        print("Context: \(context.title)")

        do {
            try {
                await APIService.shared.uploadRide(title: context.title, description: context.description, isPublic: context.isPublic, imageUris: context.imageUris, ride: context.ride, rideData: context.rideData, totalDistance: context.totalDistance, topSpeed: context.topSpeed, dontAskToUploadNewTrail: true)
            }
        }
    } catch {
        print("❌ Error uploading ride without trail: \(error)")
    }
}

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
    return try await APIService.shared.uploadRideWithNewTrail(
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
}
