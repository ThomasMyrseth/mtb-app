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
    let mapRect: MKMapRect

    init(rideId: UUID, coordinates: [CLLocationCoordinate2D], color: Color) {
        self.rideId = rideId
        self.coordinates = coordinates
        self.color = color
        self.mapRect = Self.computeMapRect(from: coordinates)
    }

    private static func computeMapRect(from coordinates: [CLLocationCoordinate2D]) -> MKMapRect {
        guard !coordinates.isEmpty else { return .null }

        var minLat = Double.greatestFiniteMagnitude
        var maxLat = -Double.greatestFiniteMagnitude
        var minLon = Double.greatestFiniteMagnitude
        var maxLon = -Double.greatestFiniteMagnitude

        for coord in coordinates {
            minLat = min(minLat, coord.latitude)
            maxLat = max(maxLat, coord.latitude)
            minLon = min(minLon, coord.longitude)
            maxLon = max(maxLon, coord.longitude)
        }

        let sw = MKMapPoint(CLLocationCoordinate2D(latitude: minLat, longitude: minLon))
        let ne = MKMapPoint(CLLocationCoordinate2D(latitude: maxLat, longitude: maxLon))

        return MKMapRect(
            x: min(sw.x, ne.x),
            y: min(sw.y, ne.y),
            width: abs(ne.x - sw.x),
            height: abs(ne.y - sw.y)
        )
    }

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
    @Published var visibleRideSegments: [GroupedRideSegment] = []
    @Published var trailClusters: [TrailCluster] = []
    
    // MARK: - Private Properties
    
    private let locationManager = NewLocationManager.shared
    private let mapService = MapService.shared
    
    private var currentBounds: MKMapRect?
    private var previousFetch: Date = Date()
    private var fetchRegions: [FetchRegion] = []  // Combined tracker for both trails and rides
    private var zoomDebounceTask: Task<Void, Never>?
    private var lastUpdateRect: MKMapRect?
    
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
        
        // Fetch new data at most every five seconds
        if Date().timeIntervalSince(previousFetch) > 5 {
            previousFetch = Date()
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
            let latitude: Double
            let longitude: Double
            let radius: Double

            if let bounds = currentBounds {
                let center = getMapCenter(from: bounds)
                latitude = center.latitude
                longitude = center.longitude
                radius = Double(calculateRadiusForBounds(bounds))
                print("🗺️ Initial load using map center: \(String(format: "%.4f", latitude)), \(String(format: "%.4f", longitude))")
            } else if let location = locationManager.currentLocation {
                latitude = location.coordinate.latitude
                longitude = location.coordinate.longitude
                radius = 10000  // Default 10km radius
                print("🗺️ Initial load using user location: \(String(format: "%.4f", latitude)), \(String(format: "%.4f", longitude))")
            } else {
                print("🗺️ No location available for initial load")
                return
            }

            // Use combined endpoint for initial load
            let response = try await mapService.getHeatmapData(
                latitude: latitude,
                longitude: longitude,
                radius: radius,
                limit: 50
            )

            self.trails = response.trails

            // Process ride segments from combined response
            var rideDataSegments: [GroupedRideSegment] = []
            for heatmapRide in response.rides {
                let segments = HeatmapRideProcessor.processHeatmapRide(heatmapRide)
                rideDataSegments.append(contentsOf: segments)
            }
            self.rideSegments = rideDataSegments

            // Track initial fetch region
            let center = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
            fetchRegions.append(FetchRegion(center: center, radius: CLLocationDistance(radius)))

            print("📊 Initial load: \(response.trails.count) trails and \(response.rides.count) rides")

            // Update visible content after initial load
            if let bounds = currentBounds {
                updateVisibleContent(bounds)
            }

        } catch {
            print("Error in initial load: \(error)")
        }
    }
    
    private func fetchDataForBounds(_ bounds: MKMapRect) async {
        let center = getMapCenter(from: bounds)
        let radius = calculateRadiusForBounds(bounds)

        // Check if we need to fetch (single check for both trails and rides)
        let needToFetch = !isCovered(
            center: center,
            radius: Double(radius),
            by: fetchRegions
        )

        guard needToFetch else { return }

        print("🗺️ Fetching combined heatmap data at: \(String(format: "%.4f", center.latitude)), \(String(format: "%.4f", center.longitude))")

        do {
            // Single API call for both trails AND rides
            let response = try await mapService.getHeatmapData(
                latitude: center.latitude,
                longitude: center.longitude,
                radius: Double(radius),
                limit: 50
            )

            // Process trails from combined response
            trails.append(contentsOf: response.trails)

            // Process ride segments from combined response
            var rideDataSegments: [GroupedRideSegment] = []
            for heatmapRide in response.rides {
                let segments = HeatmapRideProcessor.processHeatmapRide(heatmapRide)
                rideDataSegments.append(contentsOf: segments)
            }
            rideSegments.append(contentsOf: rideDataSegments)

            // Track this fetch region
            fetchRegions.append(FetchRegion(center: center, radius: CLLocationDistance(radius)))

            print("📊 Fetched \(response.trails.count) trails and \(response.rides.count) rides")

            cleanupCache(around: center, radius: CLLocationDistance(radius))

            // Update visible content after fetching new data
            updateVisibleContent(bounds)

        } catch {
            print("Error fetching heatmap data: \(error)")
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

        fetchRegions.removeAll { region in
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
    
    private func shouldUpdate(_ rect: MKMapRect) -> Bool {
        guard let last = lastUpdateRect else {
            lastUpdateRect = rect
            return true
        }

        let dx = abs(rect.midX - last.midX)
        let dy = abs(rect.midY - last.midY)
        let movedEnough = max(dx, dy) > rect.size.width * 0.15

        if movedEnough {
            lastUpdateRect = rect
        }

        return movedEnough
    }
    
    private func updateVisibleContent(_ rect: MKMapRect) {
        guard shouldUpdate(rect) else { return }
        let newZoomLevel = calculateZoomLevel(from: rect)
        let region = MKCoordinateRegion(rect)
        let newLatitudeDelta = region.span.latitudeDelta

        latitudeDelta = newLatitudeDelta

        if newZoomLevel != currentZoomLevel {
            currentZoomLevel = newZoomLevel
            print("📍 Zoom level changed to: \(currentZoomLevel) (delta: \(String(format: "%.4f", newLatitudeDelta)))")
        }

        // Expand bounds for pre-caching (trails appear before scrolling into view)
        let expandedRect = expandRect(rect, byFactor: getExpansionFactor(for: currentZoomLevel))

        print("🔍 Total trails in cache: \(trails.count)")

        var filtered = filterTrailsInViewport(trails, bounds: expandedRect)
        print("🔍 Trails in expanded viewport: \(filtered.count)")

        if currentZoomLevel == .far {
            let beforeFilter = filtered.count
            // filtered = filtered.filter { $0.riddenBy.count >= 0 }
            print("🔍 Trails after riddenBy filter (>=0): \(filtered.count) (removed \(beforeFilter - filtered.count))")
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

        // Disable clustering for now - show trails directly at all zoom levels
        trailClusters = []

        // Filter ride segments by viewport (only relevant at close/veryClose)
        if currentZoomLevel == .close || currentZoomLevel == .veryClose {
            visibleRideSegments = rideSegments.filter { expandedRect.intersects($0.mapRect) }
            print("🚴 Showing \(visibleRideSegments.count) ride segments (of \(rideSegments.count) total)")
        } else {
            visibleRideSegments = []
        }
    }

    /// Expands an MKMapRect by a given factor (1.5 = 50% larger on each side)
    private func expandRect(_ rect: MKMapRect, byFactor factor: Double) -> MKMapRect {
        let expandedWidth = rect.size.width * factor
        let expandedHeight = rect.size.height * factor
        let deltaX = (expandedWidth - rect.size.width) / 2
        let deltaY = (expandedHeight - rect.size.height) / 2

        return MKMapRect(
            x: rect.origin.x - deltaX,
            y: rect.origin.y - deltaY,
            width: expandedWidth,
            height: expandedHeight
        )
    }

    /// Returns expansion factor based on zoom level (more aggressive at closer zooms)
    private func getExpansionFactor(for zoomLevel: ZoomLevel) -> Double {
        switch zoomLevel {
        case .far:
            return 1.3      // 30% buffer - less aggressive when zoomed out
        case .medium:
            return 1.5      // 50% buffer
        case .close:
            return 2.0      // 100% buffer - aggressive pre-caching
        case .veryClose:
            return 2.5      // 150% buffer - very aggressive at street level
        }
    }
    
    private func filterTrailsInViewport(
        _ trails: [Trail],
        bounds: MKMapRect
        ) -> [Trail] {
            trails.filter { bounds.intersects($0.mapRect) }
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

// MARK: - HeatmapRideProcessor (Utility for lightweight heatmap data)

enum HeatmapRideProcessor {

    /// Process a HeatmapRide (lightweight format) into grouped ride segments for rendering.
    /// Coordinates come as [[lng, lat, speed], ...] - already downsampled server-side.
    static func processHeatmapRide(_ heatmapRide: HeatmapRide) -> [GroupedRideSegment] {
        let coords = heatmapRide.coordinates
        guard coords.count > 1 else { return [] }

        // Extract speeds for min/max calculation
        var speeds: [Double] = []
        for coord in coords {
            let speed = coord.count > 2 ? coord[2] : 0.0
            speeds.append(speed)
        }

        let minSpeed = speeds.min() ?? 0
        let maxSpeed = speeds.max() ?? 1

        // Build colored segments
        var coloredSegments: [(coordinate: CLLocationCoordinate2D, color: Color)] = []
        for (i, coord) in coords.enumerated() {
            guard coord.count >= 2 else { continue }
            let lng = coord[0]
            let lat = coord[1]
            let speed = coord.count > 2 ? coord[2] : 0.0
            let color = gradientColor(for: speed, minSpeed: minSpeed, maxSpeed: maxSpeed)
            coloredSegments.append((CLLocationCoordinate2D(latitude: lat, longitude: lng), color))
        }

        return groupSegmentsByColor(coloredSegments, rideId: heatmapRide.rideId)
    }

    private static func groupSegmentsByColor(_ segments: [(coordinate: CLLocationCoordinate2D, color: Color)], rideId: UUID) -> [GroupedRideSegment] {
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
            ForEach(viewModel.visibleRideSegments) { segment in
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
