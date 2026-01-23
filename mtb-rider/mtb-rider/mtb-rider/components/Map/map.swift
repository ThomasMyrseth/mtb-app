//
//  map.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 08/10/2025.
//  Refactored to MVVM architecture
//

import SwiftUI
import MapKit
import CoreLocation
import Combine

// MARK: - Zoom Level Enum

enum ZoomLevel {
    case far       // delta > 0.1 (~10km view) - show clusters only
    case medium    // 0.01 < delta < 0.1 (~1km view) - show trails, no rides
    case close     // 0.005 < delta < 0.01 (~500m view) - show trails + simplified rides
    case veryClose // delta < 0.005 (~250m view) - show everything with full detail
}

// MARK: - Supporting Models

struct FetchRegion {
    let center: CLLocationCoordinate2D
    let radius: CLLocationDistance
}

struct GroupedRideSegment: Identifiable {
    let id: UUID = UUID()
    let rideId: UUID
    let coordinates: [CLLocationCoordinate2D]
    let color: Color
    
    var centroidLocation: CLLocation? {
        guard !coordinates.isEmpty else { return nil }
        let (latSum, lonSum) = coordinates.reduce((0.0, 0.0)) {
            ($0.0 + $1.latitude, $0.1 + $1.longitude)
        }
        let count = Double(coordinates.count)
        return CLLocation(latitude: latSum / count, longitude: lonSum / count)
    }
}

struct RideSegment {
    let rideId: UUID
    let coordinate: CLLocationCoordinate2D
    let speed: Double
    let color: Color
}

// MARK: - MapViewModel

@MainActor
final class MapViewModel: ObservableObject {
    
    // MARK: - Published Properties (View State)
    
    @Published var cameraPosition: MapCameraPosition = .automatic
    @Published var trails: [Trail] = []
    @Published var rideSegments: [GroupedRideSegment] = []
    @Published var selectedTrail: Trail?
    @Published var currentZoomLevel: ZoomLevel = .medium
    @Published var latitudeDelta: Double = 0.1
    @Published var visibleTrails: [Trail] = []
    @Published var trailClusters: [TrailCluster] = []
    
    // MARK: - Private Properties
    
    private let locationManager = NewLocationManager.shared
    private let mapService = MapService.shared
    
    private var currentBounds: MKMapRect?
    private var previousTrailFetch: Date = Date()
    private var trailFetchRegions: [FetchRegion] = []
    private var rideFetchRegions: [FetchRegion] = []
    private var zoomDebounceTask: Task<Void, Never>?
    
    // MARK: - Computed Properties
    
    var currentLocation: CLLocation? {
        locationManager.currentLocation
    }
    
    var isLocationTracking: Bool {
        locationManager.isTracking
    }
    
    // MARK: - Initialization
    
    init() {}
    
    // MARK: - Public Methods
    
    func onAppear() {
        startLocationTrackingIfNeeded()
        Task {
            await loadInitialTrails()
        }
    }
    
    func onMapCameraChange(_ context: MapCameraUpdateContext) {
        currentBounds = context.rect
        
        // Debounce zoom level updates (300ms)
        zoomDebounceTask?.cancel()
        zoomDebounceTask = Task {
            try? await Task.sleep(nanoseconds: 300_000_000)
            updateVisibleContent(context.rect)
        }
        
        // Fetch new trails at most every five seconds
        if Date().timeIntervalSince(previousTrailFetch) > 5 {
            previousTrailFetch = Date()
            Task {
                await fetchDataForBounds(context.rect)
            }
        }
    }
    
    func selectTrail(_ trail: Trail) {
        selectedTrail = trail
    }
    
    func clearSelectedTrail() {
        selectedTrail = nil
    }
    
    func zoomToCluster(_ cluster: TrailCluster) {
        let bounds = cluster.getBounds()
        withAnimation {
            cameraPosition = .region(bounds)
        }
    }
    
    func getSimplifiedTrailCoordinates(_ trail: Trail) -> [CLLocationCoordinate2D] {
        let locations = trail.locationCoordinates.map {
            CLLocation(latitude: $0.latitude, longitude: $0.longitude)
        }
        
        guard locations.count > 2 else {
            return trail.locationCoordinates
        }
        
        let tolerance: Double = switch currentZoomLevel {
        case .far: 50.0
        case .medium: 25.0
        case .close: 15.0
        case .veryClose: 8.0
        }
        
        let simplified = MapUtilities.simplifyPath(from: locations, tolerance: tolerance)
        return simplified.map { $0.coordinate }
    }
    
    func getLineWidthBasedOnPopularity(trail: Trail) -> CGFloat {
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
    
    func getClusterSize(cluster: TrailCluster) -> CGFloat {
        let baseSize: CGFloat = 15
        let maxSize: CGFloat = 40
        let scaleFactor = min(CGFloat(cluster.count) / 20.0, 1.0)
        return baseSize + (maxSize - baseSize) * scaleFactor
    }
    
    func getClusterColor(cluster: TrailCluster) -> Color {
        let avgPopularity = cluster.averagePopularity
        
        if avgPopularity < 5 {
            return AppColors.accentPrimary.opacity(0.6)
        } else if avgPopularity < 20 {
            return AppColors.accentPrimary.opacity(0.75)
        } else {
            return AppColors.accentPrimary.opacity(0.9)
        }
    }
    
    // MARK: - Private Methods
    
    private func startLocationTrackingIfNeeded() {
        if !locationManager.isTracking {
            locationManager.startTracking()
            print("started location tracking")
        }
    }
    
    private func loadInitialTrails() async {
        do {
            if let bounds = currentBounds {
                let center = getMapCenter(from: bounds)
                print("🗺️ Initial load using map center: \(String(format: "%.4f", center.latitude)), \(String(format: "%.4f", center.longitude))")
                let nearbyTrails: NearbyTrailsResponse = try await mapService.getNearbyTrails(
                    latitude: center.latitude,
                    longitude: center.longitude,
                    radius: Double(calculateRadiusForBounds(bounds))
                )
                self.trails = nearbyTrails.trails
            } else {
                print("🗺️ Initial load using user location (no bounds yet)")
                let nearbyTrails: NearbyTrailsResponse = try await mapService.getNearbyTrails()
                self.trails = nearbyTrails.trails
            }
        } catch {
            print("Error finding trails: \(error)")
        }
    }
    
    private func fetchDataForBounds(_ bounds: MKMapRect) async {
        do {
            let center = getMapCenter(from: bounds)
            let radius = calculateRadiusForBounds(bounds)
            
            let needToFetchTrails = !isCovered(
                center: center,
                radius: Double(radius),
                by: trailFetchRegions
            )
            
            let needToFetchRides = !isCovered(
                center: center,
                radius: Double(radius),
                by: rideFetchRegions
            )
            
            print("🗺️ Fetching trails at map center: \(String(format: "%.4f", center.latitude)), \(String(format: "%.4f", center.longitude))")
            
            if needToFetchTrails {
                let nearbyTrails: NearbyTrailsResponse = try await mapService.getNearbyTrails(
                    latitude: center.latitude,
                    longitude: center.longitude,
                    radius: Double(calculateRadiusForBounds(bounds))
                )
                
                trailFetchRegions.append(FetchRegion(center: center, radius: CLLocationDistance(radius)))
                trails.append(contentsOf: nearbyTrails.trails)
            }
            
            print("making nearby rideData request...")
            if needToFetchRides {
                let nearbyRideData: [NearbyRidesResponse] = try await mapService.getNeabyRideData(
                    latitude: center.latitude,
                    longitude: center.longitude,
                    radius: Double(calculateRadiusForBounds(bounds))
                )
                
                var rideDataSegments: [GroupedRideSegment] = []
                for nRD in nearbyRideData {
                    let downsampleDistance = getZoomAwareDownsampleDistance()
                    let segments = RideSegmentProcessor.getRideSegmentColor(rideData: nRD.rideData, minDistance: downsampleDistance)
                    rideDataSegments.append(contentsOf: segments)
                }
                
                rideFetchRegions.append(FetchRegion(center: center, radius: CLLocationDistance(radius)))
                rideSegments.append(contentsOf: rideDataSegments)
            }
            
            cleanupCache(around: center, radius: CLLocationDistance(radius))
            
        } catch {
            print("Error finding trails and ridesegments: \(error)")
        }
    }
    
    private func cleanupCache(around center: CLLocationCoordinate2D, radius: CLLocationDistance) {
        let evictionDistance = radius * 2.5
        let centerLoc = CLLocation(latitude: center.latitude, longitude: center.longitude)
        
        trails.removeAll { trail in
            guard let loc = trail.centroidLocation else { return false }
            return centerLoc.distance(from: loc) > evictionDistance
        }
        
        rideSegments.removeAll { segment in
            guard let loc = segment.centroidLocation else { return false }
            return centerLoc.distance(from: loc) > evictionDistance
        }
        
        trailFetchRegions.removeAll { region in
            let loc = CLLocation(latitude: region.center.latitude, longitude: region.center.longitude)
            return centerLoc.distance(from: loc) > evictionDistance
        }
        
        rideFetchRegions.removeAll { region in
            let loc = CLLocation(latitude: region.center.latitude, longitude: region.center.longitude)
            return centerLoc.distance(from: loc) > evictionDistance
        }
    }
    
    private func isCovered(
        center: CLLocationCoordinate2D,
        radius: CLLocationDistance,
        by regions: [FetchRegion]
    ) -> Bool {
        let requestCenter = CLLocation(latitude: center.latitude, longitude: center.longitude)
        
        return regions.contains { region in
            let regionCenter = CLLocation(latitude: region.center.latitude, longitude: region.center.longitude)
            let d = requestCenter.distance(from: regionCenter)
            return d + radius <= region.radius
        }
    }
    
    private func getZoomAwareDownsampleDistance() -> Double {
        switch currentZoomLevel {
        case .close:
            return 30.0
        case .veryClose:
            return 20.0
        default:
            return 50.0
        }
    }
    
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
        
        latitudeDelta = newLatitudeDelta
        
        if newZoomLevel != currentZoomLevel {
            currentZoomLevel = newZoomLevel
            print("📍 Zoom level changed to: \(currentZoomLevel) (delta: \(String(format: "%.4f", newLatitudeDelta)))")
        }
        
        var filtered = filterTrailsInViewport(trails, bounds: rect)
        
        if currentZoomLevel == .far {
            filtered = filtered.filter { $0.riddenBy.count >= 2 }
        }
        
        let maxTrails: Int = switch currentZoomLevel {
        case .far: 40
        case .medium: 60
        case .close: 80
        case .veryClose: 150
        }
        
        let sortedByPopularity = filtered.sorted { $0.riddenBy.count > $1.riddenBy.count }
        visibleTrails = Array(sortedByPopularity.prefix(maxTrails))
        
        print("📊 Showing \(visibleTrails.count) trails (max \(maxTrails) at \(currentZoomLevel) zoom)")
        
        if currentZoomLevel == .far || currentZoomLevel == .medium {
            trailClusters = TrailClusteringUtility.clusterTrails(visibleTrails, forZoomLevel: currentZoomLevel)
            print("📍 Created \(trailClusters.count) clusters from \(visibleTrails.count) visible trails")
        } else {
            trailClusters = []
        }
    }
    
    private func filterTrailsInViewport(_ trails: [Trail], bounds: MKMapRect) -> [Trail] {
        return trails.filter { trail in
            guard !trail.coordinates.isEmpty else { return false }
            
            var minLat = Double.infinity
            var maxLat = -Double.infinity
            var minLng = Double.infinity
            var maxLng = -Double.infinity
            
            for coord in trail.coordinates {
                let lat = coord[1]
                let lng = coord[0]
                minLat = min(minLat, lat)
                maxLat = max(maxLat, lat)
                minLng = min(minLng, lng)
                maxLng = max(maxLng, lng)
            }
            
            let southWest = MKMapPoint(CLLocationCoordinate2D(latitude: minLat, longitude: minLng))
            let northEast = MKMapPoint(CLLocationCoordinate2D(latitude: maxLat, longitude: maxLng))
            let trailRect = MKMapRect(
                x: min(southWest.x, northEast.x),
                y: min(southWest.y, northEast.y),
                width: abs(northEast.x - southWest.x),
                height: abs(northEast.y - southWest.y)
            )
            
            return bounds.intersects(trailRect)
        }
    }
    
    private func getMapCenter(from rect: MKMapRect) -> CLLocationCoordinate2D {
        let region = MKCoordinateRegion(rect)
        return region.center
    }
    
    private func calculateRadiusForBounds(_ bounds: MKMapRect) -> Int {
        let region = MKCoordinateRegion(bounds)
        let latDelta = region.span.latitudeDelta
        let lonDelta = region.span.longitudeDelta
        
        let latMeters = latDelta * 111000
        let lonMeters = lonDelta * 111000 * cos(region.center.latitude * .pi / 180)
        let diagonalMeters = sqrt(latMeters * latMeters + lonMeters * lonMeters)
        let radius = Int(diagonalMeters * 0.6)
        
        let minRadius = 500
        let maxRadius = 50000
        let clampedRadius = max(minRadius, min(maxRadius, radius))
        
        print("📏 Calculated radius: \(clampedRadius)m for map bounds (lat delta: \(String(format: "%.4f", latDelta)))")
        
        return clampedRadius
    }
}

// MARK: - RideSegmentProcessor (Utility Class)

enum RideSegmentProcessor {
    
    static func getRideSegmentColor(rideData: [RideData], minDistance: Double = 10.0) -> [GroupedRideSegment] {
        guard !rideData.isEmpty else { return [] }
        
        let rideId = rideData[0].rideId
        let downsampledData = downsampleRideData(rideData, minDistance: minDistance)
        
        guard downsampledData.count > 1 else { return [] }
        
        var speeds: [Double] = []
        var minSpeed: Double = .infinity
        var maxSpeed: Double = -.infinity
        
        for i in 0 ..< downsampledData.count - 1 {
            let first = downsampledData[i]
            let second = downsampledData[i + 1]
            let duration = second.timestamp.timeIntervalSince(first.timestamp)
            let distance = distanceMeters(fromLat: first.latitude, fromLng: first.longitude,
                                          toLat: second.latitude, toLng: second.longitude)
            let speed = duration > 0 ? distance / duration : 0
            
            speeds.append(speed)
            minSpeed = min(minSpeed, speed)
            maxSpeed = max(maxSpeed, speed)
        }
        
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
        
        return groupSegmentsByColor(coloredSegments, rideId: rideId)
    }
    
    private static func downsampleRideData(_ rideData: [RideData], minDistance: Double) -> [RideData] {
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
        
        if let last = rideData.last, result.last?.id != last.id {
            result.append(last)
        }
        
        return result
    }
    
    private static func groupSegmentsByColor(_ segments: [RideSegment], rideId: UUID) -> [GroupedRideSegment] {
        guard !segments.isEmpty else { return [] }
        
        var grouped: [GroupedRideSegment] = []
        var currentCoordinates: [CLLocationCoordinate2D] = [segments[0].coordinate]
        var currentColor = segments[0].color
        
        for i in 1..<segments.count {
            let segment = segments[i]
            
            if segment.color == currentColor {
                currentCoordinates.append(segment.coordinate)
            } else {
                grouped.append(GroupedRideSegment(
                    rideId: rideId,
                    coordinates: currentCoordinates,
                    color: currentColor
                ))
                
                let lastCoordinate = currentCoordinates.last!
                currentCoordinates = [lastCoordinate, segment.coordinate]
                currentColor = segment.color
            }
        }
        
        if !currentCoordinates.isEmpty {
            grouped.append(GroupedRideSegment(
                rideId: rideId,
                coordinates: currentCoordinates,
                color: currentColor
            ))
        }
        
        return grouped
    }
    
    private static func distanceMeters(fromLat lat1: Double, fromLng lon1: Double, toLat lat2: Double, toLng lon2: Double) -> CLLocationDistance {
        let a = CLLocation(latitude: lat1, longitude: lon1)
        let b = CLLocation(latitude: lat2, longitude: lon2)
        return a.distance(from: b)
    }
    
    private static func gradientColor(for speed: Double, minSpeed: Double, maxSpeed: Double) -> Color {
        guard maxSpeed > minSpeed else { return .gray }
        
        let ratio = (speed - minSpeed) / (maxSpeed - minSpeed)
        let clamped = max(0, min(1, ratio))
        
        switch clamped {
        case 0..<0.3:
            return .red
        case 0.3..<0.7:
            return .yellow
        default:
            return .green
        }
    }
}

// MARK: - MapView (View Layer)

struct MapView: View {
    @StateObject private var viewModel = MapViewModel()
    
    var body: some View {
        Map(position: $viewModel.cameraPosition) {
            userLocationAnnotation
            clusterAnnotations
            trailAnnotations
            rideSegmentOverlays
        }
        .onAppear {
            viewModel.onAppear()
        }
        .onMapCameraChange { context in
            viewModel.onMapCameraChange(context)
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapPitchToggle()
            MapScaleView()
        }
        .sheet(item: $viewModel.selectedTrail) { trail in
            TrailDetailSheet(trail: trail)
                .presentationBackgroundInteraction(.enabled)
        }
    }
    
    // MARK: - View Components
    
    @MapContentBuilder
    private var userLocationAnnotation: some MapContent {
        if let currentLocation = viewModel.currentLocation {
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
    }
    
    @MapContentBuilder
    private var clusterAnnotations: some MapContent {
        ForEach(viewModel.trailClusters) { cluster in
            Annotation("\(cluster.count) trails", coordinate: cluster.coordinate) {
                ClusterAnnotationView(
                    cluster: cluster,
                    size: viewModel.getClusterSize(cluster: cluster),
                    color: viewModel.getClusterColor(cluster: cluster)
                )
                .onTapGesture {
                    viewModel.zoomToCluster(cluster)
                }
            }
        }
    }
    
    @MapContentBuilder
    private var trailAnnotations: some MapContent {
        if viewModel.currentZoomLevel != .far {
            ForEach(viewModel.visibleTrails) { trail in
                trailStartEndAnnotations(for: trail)
                trailPolyline(for: trail)
            }
        }
    }
    
    @MapContentBuilder
    private func trailStartEndAnnotations(for trail: Trail) -> some MapContent {
        if viewModel.currentZoomLevel == .close || viewModel.currentZoomLevel == .veryClose {
            // Green start point
            if let firstCoord = trail.coordinates.first {
                let clCoordinate = CLLocationCoordinate2D(latitude: firstCoord[1], longitude: firstCoord[0])
                Annotation(trail.name, coordinate: clCoordinate) {
                    TrailPointAnnotationView(color: .green)
                        .onTapGesture {
                            viewModel.selectTrail(trail)
                        }
                }
            }
            
            // Red end point
            if let lastCoord = trail.coordinates.last {
                let clCoordinate = CLLocationCoordinate2D(latitude: lastCoord[1], longitude: lastCoord[0])
                Annotation(trail.name, coordinate: clCoordinate) {
                    TrailPointAnnotationView(color: .red)
                        .onTapGesture {
                            viewModel.selectTrail(trail)
                        }
                }
            }
        }
    }
    
    @MapContentBuilder
    private func trailPolyline(for trail: Trail) -> some MapContent {
        let isSelected = viewModel.selectedTrail?.id == trail.id
        let coordinates = viewModel.getSimplifiedTrailCoordinates(trail)
        let lineWidth = viewModel.getLineWidthBasedOnPopularity(trail: trail)
        
        if isSelected {
            // White outline for selected trail
            MapPolyline(coordinates: coordinates)
                .stroke(.white, lineWidth: lineWidth + 6)
            
            // Main line for selected trail
            MapPolyline(coordinates: coordinates)
                .stroke(AppColors.accentPrimary, lineWidth: lineWidth + 2)
        } else {
            // Normal trail rendering
            MapPolyline(coordinates: coordinates)
                .stroke(AppColors.accentPrimary, lineWidth: lineWidth)
        }
    }
    
    @MapContentBuilder
    private var rideSegmentOverlays: some MapContent {
        if viewModel.currentZoomLevel == .close || viewModel.currentZoomLevel == .veryClose {
            ForEach(viewModel.rideSegments) { segment in
                MapPolyline(coordinates: segment.coordinates)
                    .stroke(segment.color, lineWidth: 3.0)
            }
        }
    }
}

// MARK: - Reusable Annotation Views

struct ClusterAnnotationView: View {
    let cluster: TrailCluster
    let size: CGFloat
    let color: Color
    
    var body: some View {
        ZStack {
            Circle()
                .fill(color)
                .frame(width: size, height: size)
            Circle()
                .stroke(.white, lineWidth: 3)
                .frame(width: size, height: size)
            Text("\(cluster.count)")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.white)
        }
    }
}

struct TrailPointAnnotationView: View {
    let color: Color
    
    var body: some View {
        ZStack {
            Circle()
                .fill(color)
                .frame(width: 15, height: 15)
            Circle()
                .stroke(.white, lineWidth: 2)
                .frame(width: 15, height: 15)
        }
    }
}

// MARK: - TrailDetailSheet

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
                    TrailInfoColumn(title: "Difficulty", value: trail.difficultyLevel.displayName)
                    TrailInfoColumn(title: "Style", value: trail.styleType.displayName)
                    TrailInfoColumn(title: "Times Ridden", value: String(trail.riddenBy.count))
                }
                
                Text(trail.description)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                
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

struct TrailInfoColumn: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.body)
                .bold()
        }
    }
}
