//
//  map.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 08/10/2025.
//

import SwiftUI
import MapKit
import CoreLocation

struct MapView: View {
    @StateObject private var locationManager = NewLocationManager.shared
    private let mapService = MapService.shared
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var currentBounds: MKMapRect?
    @State private var trails :[Trail] = []
    @State private var rideSegments: [RideSegment] = [] //constains a list of ride data points with associated color
    @State private var selectedTrail: Trail?
    @State private var previousTrailFetch :Date = Date()


    var body: some View {
        Map(position: $cameraPosition) {
            if let currentLocation = locationManager.currentLocation {
                Annotation("You", coordinate: currentLocation.coordinate) {
                    ZStack {
                        Circle()
                            .fill(.blue)
                            .frame(width: 20, height: 20)
                        Circle()
                            .stroke(.white, lineWidth: 3)
                            .frame(width: 20, height: 20)
                    }
                }
            }

            // Display nearby trails
            ForEach(trails) { trail in
                
                //green start point
                if let firstCoord = trail.coordinates.first {
                    let clCoordinate = CLLocationCoordinate2D(latitude: firstCoord[1], longitude: firstCoord[0])
                    // Add annotation at start of trail
                    Annotation(trail.name, coordinate: clCoordinate) {
                        ZStack {
                            Circle()
                                .fill(.green)
                                .frame(width: 15, height: 15)
                            Circle()
                                .stroke(.white, lineWidth: 2)
                                .frame(width: 15, height: 15)
                        }
                        .onTapGesture {
                            selectedTrail = trail
                        }
                    }
                }
                
                //red end point
                if let lastCoord = trail.coordinates.last {
                    let clCoordinate = CLLocationCoordinate2D(latitude: lastCoord[1], longitude: lastCoord[0])
                    Annotation(trail.name, coordinate: clCoordinate) {
                        ZStack {
                            Circle()
                                .fill(.red)
                                .frame(width: 15, height: 15)
                            Circle()
                                .stroke(.white, lineWidth: 2)
                                .frame(width: 15, height: 15)
                        }
                        .onTapGesture {
                            selectedTrail = trail
                        }
                    }
                }

                // Draw trail path
                MapPolyline(coordinates: trail.locationCoordinates)
                .stroke(.blue, lineWidth: getLineWidthBasedOnPopularity(trail: trail))
            }
            
            
            //display colored polylines marking rideData with Apple Watch glow effect
            ForEach(rideSegments) { rs in
                let startCoordinate :CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: rs.startLat, longitude: rs.startLng)
                let endCoordinate :CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: rs.endLat, longitude: rs.endLng)

                // Glow layer (wider, semi-transparent)
                MapPolyline(coordinates: [startCoordinate, endCoordinate])
                    .stroke(rs.color.opacity(0.3), lineWidth: 8.0)

                // Middle glow layer
                MapPolyline(coordinates: [startCoordinate, endCoordinate])
                    .stroke(rs.color.opacity(0.6), lineWidth: 5.0)

                // Core line (solid color)
                MapPolyline(coordinates: [startCoordinate, endCoordinate])
                    .stroke(rs.color, lineWidth: 3.0)
            }
            
            
            
        }
        .onAppear {
            // Start location tracking if not already tracking
            if !locationManager.isTracking {
                locationManager.startTracking()
                print("started location tracking")
            }

            // Load nearby trails
            Task {
                do {
                    let nearbyTrails: NearbyTrailsResponse = try await mapService.getNearbyTrails()
                    await MainActor.run {
                        self.trails = nearbyTrails.trails
                    }
                } catch {
                    print("Error finding trails: \(error)")
                }
            }
        }
        .onMapCameraChange { context in

            currentBounds = context.rect

            // Print bounds for debugging - you can replace this with your data fetch logic
            // print("Camera bounds changed:")
            //print("  - Center: \(context.region.center.latitude), \(context.region.center.longitude)")
            //print("  - Span: \(context.region.span.latitudeDelta)° lat, \(context.region.span.longitudeDelta)° lon")
            //print("  - Rect origin: \(context.rect.origin)")
            //print("  - Rect size: \(context.rect.size)")

            // fetch new trails at most every ten seconds
            if Date().timeIntervalSince(previousTrailFetch) > 10 {
                self.previousTrailFetch = Date()
                fetchDataForBounds(context.rect)
            }
        
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapPitchToggle()
            MapScaleView()
        }
        .sheet(item: $selectedTrail) { trail in
            TrailDetailSheet(trail: trail)
        }
    }

    private func fetchDataForBounds(_ bounds: MKMapRect) {
        Task {
            do {
                print("making nearby trails request...")
                let nearbyTrails: NearbyTrailsResponse = try await mapService.getNearbyTrails()
                print("making neaby rideData request...")
                let nearbyRideData :[NearbyRidesResponse] = try await mapService.getNeabyRideData()
                
                var rideDataSegments :[RideSegment] = []
                for nRD in nearbyRideData {
                    let segments = getRideSegmentColor(rideData: nRD.rideData)
                    rideDataSegments.append(contentsOf: segments)
                }
                
                print("recieved \((rideDataSegments.count)) rideSegments")
                
                
                await MainActor.run {
                    self.trails = nearbyTrails.trails
                    self.rideSegments = rideDataSegments
                }
            } catch {
                print("Error finding trails and ridesegments: \(error)")
            }
        }
    }
    
    private func getLineWidthBasedOnPopularity(trail: Trail) -> CGFloat {
        let riddenByCount = trail.riddenBy.count

        if riddenByCount < 5 {
            return 4.0
        } else if riddenByCount < 10 {
            return 5.0
        } else if riddenByCount < 30 {
            return 5.0
        } else if riddenByCount < 50 {
            return 7.0
        } else {
            return 10.0
        }
    }
}

struct TrailDetailSheet: View {
    let trail: Trail
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                Text(trail.name)
                    .font(.title)
                    .bold()

                HStack(spacing: 20) {
                    VStack(alignment: .leading) {
                        Text("Difficulty")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(trail.difficultyLevel.displayName)
                            .font(.body)
                            .bold()
                    }

                    VStack(alignment: .leading) {
                        Text("Style")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(trail.styleType.displayName)
                            .font(.body)
                            .bold()
                    }
                    
                    VStack(alignment: .leading) {
                        Text("times ridden")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(String(trail.riddenBy.count))
                    }
                }
                
                Text(trail.description)
                    .lineLimit(nil)            // allow unlimited lines
                    .fixedSize(horizontal: false, vertical: true) // expand vertically to fit wrapped text

                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct RideSegment: Identifiable {
    let id: UUID = UUID()
    let rideId: UUID
    let index: Int
    let startLat: Double
    let endLat: Double
    let startLng: Double
    let endLng: Double
    let duration: Double
    let speed: Double // m/s
    var color: Color
}

private func getRideSegmentColor(rideData :[RideData]) -> [RideSegment] {
    var segments: [RideSegment] = []
    var minSpeed :Double = 1000.0
    var maxSpeed :Double = -1000.0

    // First pass: create segments and find min/max speeds
    for i in 0 ..< rideData.count - 1 {
        let firstCoordinate = rideData[i]
        let secondCoordinate = rideData[i+1]
        let duration = secondCoordinate.timestamp.timeIntervalSince(firstCoordinate.timestamp) //seconds
        let distance = distanceMeters(fromLat: secondCoordinate.latitude, fromLng: secondCoordinate.longitude, toLat: firstCoordinate.latitude, toLng: firstCoordinate.longitude)
        let speed = duration > 0 ? distance / duration : -1

        if (speed < minSpeed) {minSpeed = speed}
        if (speed > maxSpeed) {maxSpeed = speed}

        // Create segment
        let segment = RideSegment(
            rideId: firstCoordinate.rideId,
            index: i,
            startLat: firstCoordinate.latitude,
            endLat: secondCoordinate.latitude,
            startLng: firstCoordinate.longitude,
            endLng: secondCoordinate.longitude,
            duration: duration,
            speed: speed,
            color: .pink //temporaryc color
        )
        segments.append(segment)
    }

    // Second pass: update the colors based on min/max speeds
    let coloredSegments = segments.map { segment -> RideSegment in
        let color = gradientColor(for: segment.speed, minSpeed: minSpeed, maxSpeed: maxSpeed)
        var updated = segment
        updated.color = color
        return updated
    }

    return coloredSegments
}

private func distanceMeters(fromLat lat1: Double, fromLng lon1: Double, toLat lat2: Double, toLng lon2: Double) -> CLLocationDistance {
    let a = CLLocation(latitude: lat1, longitude: lon1)
    let b = CLLocation(latitude: lat2, longitude: lat2)
    return a.distance(from: b) // meters
}


private func gradientColor(for speed: Double, minSpeed: Double, maxSpeed: Double) -> Color {
    guard maxSpeed > minSpeed else { return .gray }

    // Normalize speed to 0 → 1 range
    let ratio = (speed - minSpeed) / (maxSpeed - minSpeed)
    let clamped = max(0, min(1, ratio))

    // Slowest 30% = red, middle 40% = yellow, fastest 30% = green
    switch clamped {
    case 0..<0.3:
        return .red
    case 0.3..<0.7:
        return .yellow
    default:
        return .green
    }
}
