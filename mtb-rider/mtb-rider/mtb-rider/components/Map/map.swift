//
//  map.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 08/10/2025.
//

import SwiftUI
import MapKit
import CoreLocation

// Zoom levels based on map's latitudeDelta
enum ZoomLevel {
    case far       // delta > 0.1 (~10km view) - show clusters only
    case medium    // 0.01 < delta < 0.1 (~1km view) - show trails, no rides
    case close     // 0.005 < delta < 0.01 (~500m view) - show trails + simplified rides
    case veryClose // delta < 0.005 (~250m view) - show everything with full detail
}

struct MapView: View {
    @StateObject private var locationManager = NewLocationManager.shared
    private let mapService = MapService.shared
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var currentBounds: MKMapRect?
    @State private var trails :[Trail] = []
    @State private var rideSegments: [GroupedRideSegment] = [] //contains grouped polylines with color
    @State private var selectedTrail: Trail?
    @State private var previousTrailFetch :Date = Date()

    // Zoom-aware rendering state
    @State private var currentZoomLevel: ZoomLevel = .medium
    @State private var latitudeDelta: Double = 0.1
    @State private var visibleTrails: [Trail] = []
    @State private var trailClusters: [TrailCluster] = []
    @State private var zoomDebounceTask: Task<Void, Never>?


    var body: some View {
        Map(position: $cameraPosition) {
            if let currentLocation = locationManager.currentLocation {
                Annotation("You", coordinate: currentLocation.coordinate) {
                    ZStack {
                        Circle()
                            .fill(AppColors.accentPrimary)
                            .frame(width: 20, height: 20)
                        Circle()
                            .stroke(.white, lineWidth: 3)
                            .frame(width: 20, height: 20)
                    }
                }
            }

            // Display clusters at far/medium zoom
            ForEach(trailClusters) { cluster in
                Annotation("\(cluster.count) trails", coordinate: cluster.coordinate) {
                    ZStack {
                        Circle()
                            .fill(getClusterColor(cluster: cluster))
                            .frame(width: getClusterSize(cluster: cluster), height: getClusterSize(cluster: cluster))
                        Circle()
                            .stroke(.white, lineWidth: 3)
                            .frame(width: getClusterSize(cluster: cluster), height: getClusterSize(cluster: cluster))
                        Text("\(cluster.count)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                    }
                    .onTapGesture {
                        zoomToCluster(cluster)
                    }
                }
            }

            // Display individual trails (only at medium, close, veryClose zoom)
            if currentZoomLevel != .far {
                ForEach(visibleTrails) { trail in
                    // Only show start/end annotations at close and veryClose zoom
                    if currentZoomLevel == .close || currentZoomLevel == .veryClose {
                        //green start point
                        if let firstCoord = trail.coordinates.first {
                            let clCoordinate = CLLocationCoordinate2D(latitude: firstCoord[1], longitude: firstCoord[0])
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
                    }

                    // Draw trail path (simplified based on zoom level)
                    MapPolyline(coordinates: getSimplifiedTrailCoordinates(trail))
                    .stroke(AppColors.accentPrimary, lineWidth: getLineWidthBasedOnPopularity(trail: trail))
                }
            }
            // Display ride data (only at close and veryClose zoom)
            if currentZoomLevel == .close || currentZoomLevel == .veryClose {
                ForEach(rideSegments) { segment in
                    MapPolyline(coordinates: segment.coordinates)
                        .stroke(segment.color, lineWidth: 3.0)
                }
            }
            
            
            
        }
        .onAppear {
            // Start location tracking if not already tracking
            if !locationManager.isTracking {
                locationManager.startTracking()
                print("started location tracking")
            }

            // Load nearby trails based on map center (or user location as fallback)
            Task {
                do {
                    if let bounds = currentBounds {
                        // Use map center if bounds are available
                        let center = getMapCenter(from: bounds)
                        print("🗺️ Initial load using map center: \(String(format: "%.4f", center.latitude)), \(String(format: "%.4f", center.longitude))")
                        let nearbyTrails: NearbyTrailsResponse = try await mapService.getNearbyTrails(
                            latitude: center.latitude,
                            longitude: center.longitude,
                            radius: Double(calculateRadiusForBounds(bounds))
                        )
                        await MainActor.run {
                            self.trails = nearbyTrails.trails
                        }
                    } else {
                        // Fallback to user location on first load
                        print("🗺️ Initial load using user location (no bounds yet)")
                        let nearbyTrails: NearbyTrailsResponse = try await mapService.getNearbyTrails()
                        await MainActor.run {
                            self.trails = nearbyTrails.trails
                        }
                    }
                } catch {
                    print("Error finding trails: \(error)")
                }
            }
        }
        .onMapCameraChange { context in
            currentBounds = context.rect

            // Debounce zoom level updates (300ms - increased for better performance)
            zoomDebounceTask?.cancel()
            zoomDebounceTask = Task {
                try? await Task.sleep(nanoseconds: 300_000_000) // Was 200ms, now 300ms
                await MainActor.run {
                    updateVisibleContent(context.rect)
                }
            }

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
                // Extract map center coordinates
                let center = getMapCenter(from: bounds)

                print("🗺️ Fetching trails at map center: \(String(format: "%.4f", center.latitude)), \(String(format: "%.4f", center.longitude))")

                // Fetch trails and rides based on map center (not user location)
                let nearbyTrails: NearbyTrailsResponse = try await mapService.getNearbyTrails(
                    latitude: center.latitude,
                    longitude: center.longitude,
                    radius: Double(calculateRadiusForBounds(bounds))
                )

                print("making neaby rideData request...")
                let nearbyRideData :[NearbyRidesResponse] = try await mapService.getNeabyRideData(
                    latitude: center.latitude,
                    longitude: center.longitude,
                    radius: Double(calculateRadiusForBounds(bounds))
                )

                var rideDataSegments :[GroupedRideSegment] = []
                for nRD in nearbyRideData {
                    let downsampleDistance = getZoomAwareDownsampleDistance()
                    let segments = getRideSegmentColor(rideData: nRD.rideData, minDistance: downsampleDistance)
                    rideDataSegments.append(contentsOf: segments)
                }


                await MainActor.run {
                    self.trails = nearbyTrails.trails
                    self.rideSegments = rideDataSegments
                }
            } catch {
                print("Error finding trails and ridesegments: \(error)")
            }
        }
    }

    private func getZoomAwareDownsampleDistance() -> Double {
        switch currentZoomLevel {
        case .close:
            return 30.0  // Was 15m, now 30m - much more aggressive
        case .veryClose:
            return 20.0  // Was 10m, now 20m - still reduced
        default:
            return 50.0  // Was 20m, now 50m - even more aggressive fallback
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

    // MARK: - Zoom Detection

    private func calculateZoomLevel(from rect: MKMapRect) -> ZoomLevel {
        let region = MKCoordinateRegion(rect)
        let delta = region.span.latitudeDelta

        if delta > 0.1 {
            return .far
        } else if delta > 0.01 {
            return .medium
        } else if delta > 0.005 {
            return .close
        } else {
            return .veryClose
        }
    }

    private func updateVisibleContent(_ rect: MKMapRect) {
        let newZoomLevel = calculateZoomLevel(from: rect)
        let region = MKCoordinateRegion(rect)
        let newLatitudeDelta = region.span.latitudeDelta

        // Update zoom level and delta
        latitudeDelta = newLatitudeDelta

        // Only update if zoom level changed (avoid unnecessary recalculations)
        if newZoomLevel != currentZoomLevel {
            currentZoomLevel = newZoomLevel
            print("📍 Zoom level changed to: \(currentZoomLevel) (delta: \(String(format: "%.4f", newLatitudeDelta)))")
        }

        // Filter trails to only those visible in viewport
        var filtered = filterTrailsInViewport(trails, bounds: rect)

        // Only filter unpopular trails at far zoom (less restrictive)
        if currentZoomLevel == .far {
            filtered = filtered.filter { $0.riddenBy.count >= 2 }
        }

        // Apply more generous limits based on zoom level
        let maxTrails: Int = switch currentZoomLevel {
        case .far: 40        // Increased from 20
        case .medium: 60     // Increased from 30
        case .close: 80      // Increased from 50
        case .veryClose: 150 // Increased from 100
        }

        // Sort by popularity and take top N
        let sortedByPopularity = filtered.sorted { $0.riddenBy.count > $1.riddenBy.count }
        visibleTrails = Array(sortedByPopularity.prefix(maxTrails))

        print("📊 Showing \(visibleTrails.count) trails (max \(maxTrails) at \(currentZoomLevel) zoom)")

        // Update clusters for far and medium zoom levels
        if currentZoomLevel == .far || currentZoomLevel == .medium {
            trailClusters = TrailClusteringUtility.clusterTrails(visibleTrails, forZoomLevel: currentZoomLevel)
            print("📍 Created \(trailClusters.count) clusters from \(visibleTrails.count) visible trails")
        } else {
            trailClusters = []
        }
    }

    private func filterTrailsInViewport(_ trails: [Trail], bounds: MKMapRect) -> [Trail] {
        return trails.filter { trail in
            guard let firstCoord = trail.coordinates.first else { return false }
            let coordinate = CLLocationCoordinate2D(latitude: firstCoord[1], longitude: firstCoord[0])
            let point = MKMapPoint(coordinate)
            return bounds.contains(point)
        }
    }

    // MARK: - Polyline Simplification

    private func getSimplifiedTrailCoordinates(_ trail: Trail) -> [CLLocationCoordinate2D] {
        let locations = trail.locationCoordinates.map {
            CLLocation(latitude: $0.latitude, longitude: $0.longitude)
        }

        guard locations.count > 2 else {
            return trail.locationCoordinates
        }

        // Moderate tolerance based on zoom level (balanced for performance)
        let tolerance: Double = switch currentZoomLevel {
        case .far: 50.0      // Moderate simplification for far zoom
        case .medium: 25.0   // Light simplification for medium zoom
        case .close: 15.0    // Minimal simplification for close zoom
        case .veryClose: 8.0 // Near-original detail for very close zoom
        }

        let simplified = MapUtilities.simplifyPath(from: locations, tolerance: tolerance)
        return simplified.map { $0.coordinate }
    }

    private func zoomToCluster(_ cluster: TrailCluster) {
        let bounds = cluster.getBounds()
        withAnimation {
            cameraPosition = .region(bounds)
        }
    }

    // MARK: - Map Center Helper

    private func getMapCenter(from rect: MKMapRect) -> CLLocationCoordinate2D {
        let region = MKCoordinateRegion(rect)
        return region.center
    }

    // MARK: - Radius Calculator

    private func calculateRadiusForBounds(_ bounds: MKMapRect) -> Int {
        // Calculate the diagonal distance of the visible map rect in meters
        let region = MKCoordinateRegion(bounds)

        // Get the span in degrees
        let latDelta = region.span.latitudeDelta
        let lonDelta = region.span.longitudeDelta

        // Convert degrees to meters (approximate)
        // 1 degree latitude = ~111km
        // 1 degree longitude varies by latitude, but we'll use a simple approximation
        let latMeters = latDelta * 111000
        let lonMeters = lonDelta * 111000 * cos(region.center.latitude * .pi / 180)

        // Calculate diagonal distance
        let diagonalMeters = sqrt(latMeters * latMeters + lonMeters * lonMeters)

        // Use half the diagonal to ensure we fetch trails across the entire visible area
        // Add 20% buffer to account for panning
        let radius = Int(diagonalMeters * 0.6)

        // Clamp between reasonable limits
        let minRadius = 500   // 500m minimum
        let maxRadius = 50000 // 50km maximum

        let clampedRadius = max(minRadius, min(maxRadius, radius))

        print("📏 Calculated radius: \(clampedRadius)m for map bounds (lat delta: \(String(format: "%.4f", latDelta)))")

        return clampedRadius
    }

    // MARK: - Cluster Visualization

    private func getClusterSize(cluster: TrailCluster) -> CGFloat {
        // Scale cluster size based on trail count (15-40pt range)
        let baseSize: CGFloat = 15
        let maxSize: CGFloat = 40
        let scaleFactor = min(CGFloat(cluster.count) / 20.0, 1.0)
        return baseSize + (maxSize - baseSize) * scaleFactor
    }

    private func getClusterColor(cluster: TrailCluster) -> Color {
        // Color based on average popularity
        let avgPopularity = cluster.averagePopularity

        if avgPopularity < 5 {
            return AppColors.accentPrimary.opacity(0.6)
        } else if avgPopularity < 20 {
            return AppColors.accentPrimary.opacity(0.75)
        } else {
            return AppColors.accentPrimary.opacity(0.9)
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

func getRideSegmentColor(rideData :[RideData], minDistance: Double = 10.0) -> [GroupedRideSegment] {
    guard !rideData.isEmpty else { return [] }

    let rideId = rideData[0].rideId

    // Step 1: Downsample GPS points (use zoom-aware distance)
    let downsampledData = downsampleRideData(rideData, minDistance: minDistance)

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
