//
//  makeNewTrail.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 28/10/2025.
//
import SwiftUI
import MapKit
import CoreLocation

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


struct UnmappedLapDetails: Identifiable {
    let id = UUID()
    let lapData: UnmappedLap?
    var hasLapData: Bool { lapData != nil }
    var lapNumber: Int? { lapData?.lap }
    var coordinates: [[Double]] { lapData?.coordinates ?? [] }
    
    var trailName: String = ""
    var trailDescription: String = ""
    var difficulty: TrailDifficulty = .intermediate
    var style: TrailStyle = .trail
    var skip: Bool = false
}

struct MakeNewTrailPublicView: View {
    let context: RideUploadContext
    let onFinished: () -> Void

    @State private var lapDetails: [UnmappedLapDetails]
    @State private var currentTabIndex: Int = 0
    @State private var isUploading: Bool = false
    @State private var showError: Bool = false
    @State private var errorMessage: String = ""
    @State private var showTrailReview: Bool = false
    @State private var uploadedTrails: [Trail] = []

    @Environment(\.dismiss) private var dismiss
    @Environment(\.presentationMode) var presentationMode

    init(context: RideUploadContext, onFinished: @escaping () -> Void) {
        self.context = context
        self.onFinished = onFinished
        let initialDetails = context.unmappedLaps.isEmpty 
            ? [UnmappedLapDetails(lapData: nil)] 
            : context.unmappedLaps.map { UnmappedLapDetails(lapData: $0) }
        self._lapDetails = State(initialValue: initialDetails)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TabView(selection: $currentTabIndex) {
                ForEach(0..<lapDetails.count, id: \.self) { index in
                    LapDetailsFormView(
                        details: $lapDetails[index],
                        totalLaps: lapDetails.count,
                        currentIndex: index,
                        context: context
                    )
                    .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .always))
            .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .always))

            Button(action: {
                if currentTabIndex < lapDetails.count - 1 {
                    withAnimation { currentTabIndex += 1 }
                } else {
                    Task { await uploadTrailAndRide(onFinished: onFinished) }
                }
            }) {
                if isUploading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .frame(maxWidth: .infinity)
                } else {
                    Text(currentTabIndex < lapDetails.count - 1 ? "Next Lap" : "Submit & Upload")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding()
            .background((lapDetails[currentTabIndex].skip || !lapDetails[currentTabIndex].trailName.isEmpty) ? AppColors.accentPrimary : Color.gray)
            .cornerRadius(Spacing.radiusMedium)
            .disabled((!lapDetails[currentTabIndex].skip && lapDetails[currentTabIndex].trailName.isEmpty) || isUploading)
            .padding(.horizontal)
            .padding(.bottom, 10)
        }
        .navigationTitle(lapDetails.count > 1 ? "Uncharted Laps" : "New Trail")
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

    private func uploadTrailAndRide(onFinished: () -> Void) async {
        isUploading = true

        do {
            let validTrails = lapDetails.filter { !$0.skip && !$0.trailName.isEmpty }
            
            if validTrails.isEmpty {
                // If user skipped all laps, just upload ride without trails
                await uploadRideWithoutTrail(context: context)
                await MainActor.run {
                    isUploading = false
                    onFinished()
                }
                return
            }
            
            // Build trail models
            let newTrails = validTrails.map { detail -> Trail in
                let coordinates = detail.hasLapData 
                    ? detail.coordinates 
                    : context.rideData.map { [$0.longitude, $0.latitude] }
                    
                return Trail(
                    createdAt: Date(),
                    description: detail.trailDescription,
                    distanceFromStart: 0.0,
                    name: detail.trailName,
                    style: detail.style.rawValue,
                    coordinates: coordinates,
                    averageDifficulty: Double(detail.difficulty.intValue),
                )
            }

            // Upload ride with the new trail(s)
            let post = try await APIService.shared.uploadRideWithNewTrails(
                title: context.title,
                description: context.description,
                isPublic: context.isPublic,
                imageUrls: context.uploadedImageUrls,
                ride: context.ride,
                rideData: context.rideData,
                newTrails: newTrails,
                detectedTrailIds: context.detectedTrailIds
            )
            
            try? await RideService.shared.markRideAsSynced(ride: context.ride)
            
            // clear caches to display the new trail
            CacheManager.invalidateAllCaches()

            print("✅ Successfully created trails and uploaded ride")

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

struct LapDetailsFormView: View {
    @Binding var details: UnmappedLapDetails
    let totalLaps: Int
    let currentIndex: Int
    let context: RideUploadContext

    var body: some View {
        VStack(spacing: 0) {
            Text(totalLaps > 1 ? "Lap \(details.lapNumber ?? currentIndex + 1) of \(totalLaps)" : "Tell us all about it!")
                .font(.largeTitle)
                .bold()
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.top)

            let mapCoords = details.hasLapData
                ? details.coordinates
                : context.rideData.map { [$0.longitude, $0.latitude] }

            if !mapCoords.isEmpty {
                CoordinateMapView(coordinates: mapCoords)
                    .frame(height: 180)
                    .cornerRadius(12)
                    .clipped()
                    .padding(.horizontal)
                    .padding(.top, 8)
            }

            if totalLaps > 1 {
                Toggle("Skip this lap", isOn: $details.skip)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)
                    .padding(.horizontal)
                    .padding(.vertical)
            }

            Form {
                if !details.skip {
                    Section(header: Text("Trail Details")) {
                        TextField("Trail name (e.g. Whistler Blue Line)", text: $details.trailName)

                        TextField("Description", text: $details.trailDescription, axis: .vertical)
                            .lineLimit(3...6)
                    }

                    Section(header: Text("Difficulty & Style")) {
                        Picker("Difficulty", selection: $details.difficulty) {
                            ForEach(TrailDifficulty.allCases.filter { $0 != .unknown }, id: \.self) { level in
                                Text(level.displayName).tag(level)
                            }
                        }

                        Picker("Style", selection: $details.style) {
                            ForEach(TrailStyle.allCases.filter { $0 != .unknown }, id: \.self) { s in
                                Text(s.displayName).tag(s)
                            }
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
            .opacity(details.skip ? 0.5 : 1.0)
        }
    }
}

// MARK: - Shared Map

struct CoordinateMapView: View {
    let coordinates: [[Double]]  // [lon, lat] pairs

    private var clCoordinates: [CLLocationCoordinate2D] {
        coordinates.compactMap { c in
            guard c.count >= 2 else { return nil }
            return CLLocationCoordinate2D(latitude: c[1], longitude: c[0])
        }
    }

    private var region: MKCoordinateRegion {
        let coords = clCoordinates
        guard !coords.isEmpty else { return MKCoordinateRegion() }
        var minLat = coords[0].latitude, maxLat = coords[0].latitude
        var minLon = coords[0].longitude, maxLon = coords[0].longitude
        for c in coords {
            minLat = min(minLat, c.latitude); maxLat = max(maxLat, c.latitude)
            minLon = min(minLon, c.longitude); maxLon = max(maxLon, c.longitude)
        }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(
                latitudeDelta: max((maxLat - minLat) * 1.4, 0.002),
                longitudeDelta: max((maxLon - minLon) * 1.4, 0.002)
            )
        )
    }

    var body: some View {
        Map(initialPosition: .region(region)) {
            MapPolyline(coordinates: clCoordinates)
                .stroke(AppColors.accentPrimary, lineWidth: 3)
            if let start = clCoordinates.first {
                Annotation("", coordinate: start) {
                    Circle().fill(.green).frame(width: 10, height: 10)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                }
            }
            if let end = clCoordinates.last {
                Annotation("", coordinate: end) {
                    Circle().fill(AppColors.danger).frame(width: 10, height: 10)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic))
        .disabled(true)
    }
}

// MARK: - Upload Functions

func uploadRideWithoutTrail(context: RideUploadContext) async {
    do {
        _ = try await APIService.shared.uploadRide(
            title: context.title,
            description: context.description,
            isPublic: context.isPublic,
            imageUris: context.imageUris,
            preUploadedImageUrls: context.uploadedImageUrls,
            ride: context.ride,
            rideData: context.rideData,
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
