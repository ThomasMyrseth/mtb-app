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
    @State private var rideSegments: [GroupedRideSegment] = [] //contains grouped polylines with color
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
            
            
            //display colored polylines marking rideData (optimized - grouped by color)
            ForEach(rideSegments) { segment in
                MapPolyline(coordinates: segment.coordinates)
                    .stroke(segment.color, lineWidth: 3.0)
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
                
                var rideDataSegments :[GroupedRideSegment] = []
                for nRD in nearbyRideData {
                    let segments = getRideSegmentColor(rideData: nRD.rideData)
                    rideDataSegments.append(contentsOf: segments)
                }

                print("received \(rideDataSegments.count) grouped ride segments (optimized from \(nearbyRideData.reduce(0) { $0 + $1.rideData.count }) total points)")
                
                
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

// Grouped polyline segment with continuous coordinates
struct GroupedRideSegment: Identifiable {
    let id: UUID = UUID()
    let rideId: UUID
    let coordinates: [CLLocationCoordinate2D]
    let color: Color
}

// Individual segment (used temporarily during processing)
struct RideSegment {
    let rideId: UUID
    let coordinate: CLLocationCoordinate2D
    let speed: Double
    let color: Color
}

private func getRideSegmentColor(rideData :[RideData]) -> [GroupedRideSegment] {
    guard !rideData.isEmpty else { return [] }

    let rideId = rideData[0].rideId

    // Step 1: Downsample GPS points (keep points >10m apart)
    let downsampledData = downsampleRideData(rideData, minDistance: 10.0)

    guard downsampledData.count > 1 else { return [] }

    // Step 2: Calculate speeds and find min/max
    var speeds: [Double] = []
    var minSpeed: Double = .infinity
    var maxSpeed: Double = -.infinity

    for i in 0 ..< downsampledData.count - 1 {
        let first = downsampledData[i]
        let second = downsampledData[i+1]
        let duration = second.timestamp.timeIntervalSince(first.timestamp)
        let distance = distanceMeters(fromLat: first.latitude, fromLng: first.longitude,
                                      toLat: second.latitude, toLng: second.longitude)
        let speed = duration > 0 ? distance / duration : 0

        speeds.append(speed)
        minSpeed = min(minSpeed, speed)
        maxSpeed = max(maxSpeed, speed)
    }

    // Step 3: Create colored segments
    var coloredSegments: [RideSegment] = []
    for (i, point) in downsampledData.enumerated() {
        let speed = i < speeds.count ? speeds[i] : speeds.last ?? 0
        let color = gradientColor(for: speed, minSpeed: minSpeed, maxSpeed: maxSpeed)

        coloredSegments.append(RideSegment(
            rideId: rideId,
            coordinate: CLLocationCoordinate2D(latitude: point.latitude, longitude: point.longitude),
            speed: speed,
            color: color
        ))
    }

    // Step 4: Group consecutive segments with same color
    return groupSegmentsByColor(coloredSegments, rideId: rideId)
}

// Downsample ride data to reduce point density
private func downsampleRideData(_ rideData: [RideData], minDistance: Double) -> [RideData] {
    guard !rideData.isEmpty else { return [] }

    var result: [RideData] = [rideData[0]]

    for i in 1..<rideData.count {
        let lastPoint = result.last!
        let currentPoint = rideData[i]
        let distance = distanceMeters(fromLat: lastPoint.latitude, fromLng: lastPoint.longitude,
                                     toLat: currentPoint.latitude, toLng: currentPoint.longitude)

        if distance >= minDistance {
            result.append(currentPoint)
        }
    }

    // Always include the last point
    if let last = rideData.last, result.last?.id != last.id {
        result.append(last)
    }

    return result
}

// Group consecutive segments with the same color into continuous polylines
private func groupSegmentsByColor(_ segments: [RideSegment], rideId: UUID) -> [GroupedRideSegment] {
    guard !segments.isEmpty else { return [] }

    var grouped: [GroupedRideSegment] = []
    var currentCoordinates: [CLLocationCoordinate2D] = [segments[0].coordinate]
    var currentColor = segments[0].color

    for i in 1..<segments.count {
        let segment = segments[i]

        if segment.color == currentColor {
            // Same color, add to current group
            currentCoordinates.append(segment.coordinate)
        } else {
            // Color changed, save current group and start new one
            grouped.append(GroupedRideSegment(
                rideId: rideId,
                coordinates: currentCoordinates,
                color: currentColor
            ))

            // Start new group with the last coordinate from previous group to avoid gaps
            let lastCoordinate = currentCoordinates.last!
            currentCoordinates = [lastCoordinate, segment.coordinate]
            currentColor = segment.color
        }
    }

    // Add the last group
    if !currentCoordinates.isEmpty {
        grouped.append(GroupedRideSegment(
            rideId: rideId,
            coordinates: currentCoordinates,
            color: currentColor
        ))
    }

    return grouped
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
