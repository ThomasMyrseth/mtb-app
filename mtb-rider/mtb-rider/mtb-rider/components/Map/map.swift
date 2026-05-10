//
//  map.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 08/10/2025.
//  Refactored to use vector tiles for trail rendering

import SwiftUI
import MapKit
import CoreLocation
import Combine
import MapLibre


// MARK: - Zoom Level Enum

enum ZoomLevel {
    case far       // delta > 0.1 (~10km view)
    case medium    // 0.01 < delta < 0.1 (~1km view)
    case close     // 0.005 < delta < 0.01 (~500m view)
    case veryClose // delta < 0.005 (~250m view)
}

// MARK: - Supporting Models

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

// MARK: - MapViewModel (Tile-based)

@MainActor
final class MapViewModel: ObservableObject {

    // MARK: - Published Properties (View State)

    /// Map region (used by TileMapView)
    @Published var region: MKCoordinateRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 59.91, longitude: 10.75), // Oslo default
        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
    )

    /// Explicitly triggers a map animation to the current `region`
    @Published var mapRegionUpdateId: UUID = UUID()

    /// Selected trail (fetched when user taps on map)
    @Published var selectedTrail: Trail?

    /// Current zoom level for UI decisions
    @Published var currentZoomLevel: ZoomLevel = .medium

    /// Loading state for trail selection
    @Published var isLoadingTrail: Bool = false

    /// Whether to show trail tiles on the map
    @Published var showTrails: Bool = true

    /// Whether to show ride tiles on the map
    @Published var showRides: Bool = true
    
    /// Current tracking mode
    @Published var userTrackingMode: MLNUserTrackingMode = .none

    /// Whether tiles (rides/trails) are currently loading
    @Published var isTilesLoading: Bool = false

    // MARK: - Private Properties

    private let locationManager = NewLocationManager.shared
    private let apiService = APIService.shared
    private var cancellables = Set<AnyCancellable>()
    private var hasCenteredOnUser = false

    // MARK: - Computed Properties

    var currentLocation: CLLocation? {
        locationManager.currentLocation
    }

    var isLocationTracking: Bool {
        locationManager.isTracking
    }

    // MARK: - Initialization

    init() {
        // Subscribe to location updates and center map when first location arrives
        locationManager.$currentLocation
             .compactMap { $0 }
             .first()
             .receive(on: DispatchQueue.main)
             .sink { [weak self] location in
                 guard let self = self, !self.hasCenteredOnUser else { return }
                 self.hasCenteredOnUser = true
                 
                 // Update the region to center on user
                 self.region = MKCoordinateRegion(
                     center: location.coordinate,
                     span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                 )
                 self.mapRegionUpdateId = UUID()
                 
                 // Also set tracking mode to follow initially
                 self.userTrackingMode = MLNUserTrackingMode.follow
                 print("Initial location received, centered map on user and set tracking mode to .follow")
             }
             .store(in: &cancellables)

        // Subscribe to tile loading notifications
        NotificationCenter.default.publisher(for: .tileLoadingStatusChanged)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                if let isLoading = notification.userInfo?["isLoading"] as? Bool {
                    self?.isTilesLoading = isLoading
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Public Methods

    func onAppear() {
        startLocationTrackingIfNeeded()
        centerOnUserLocationIfAvailable()
    }

    func onDisappear() {
        locationManager.releaseBasicTracking()
        print("Map released basic tracking")
    }

    /// Handle region changes from the map
    func onRegionChange(_ newRegion: MKCoordinateRegion) {
        region = newRegion
        updateZoomLevel(from: newRegion)
    }

    /// Select a trail at a given coordinate (called when user taps on map)
    func selectTrailAtPoint(coordinate: CLLocationCoordinate2D) async {
        isLoadingTrail = true

        do {
            let trail = try await apiService.fetchTrailAtPoint(
                lat: coordinate.latitude,
                lng: coordinate.longitude,
                tolerance: getToleranceForZoom()
            )

            await MainActor.run {
                self.selectedTrail = trail
                self.isLoadingTrail = false
            }

            if let trail = trail {
                print("Selected trail: \(trail.name)")
            } else {
                print("No trail found at tap location")
            }

        } catch {
            print("Error selecting trail: \(error)")
            await MainActor.run {
                self.isLoadingTrail = false
            }
        }
    }

    /// Clear the selected trail
    func clearSelectedTrail() {
        selectedTrail = nil
    }

    /// Get the base URL for the tile server
    func getTileServerURL() -> String {
        // Use the same base URL as APIService
        return Constants.BASEURL
    }

    // MARK: - Private Methods

    private func startLocationTrackingIfNeeded() {
        locationManager.requestBasicTracking()
        print("Map requested basic tracking")
    }

    private func centerOnUserLocationIfAvailable() {
        guard !hasCenteredOnUser else { return }
        if let location = locationManager.currentLocation {
            hasCenteredOnUser = true
            region = MKCoordinateRegion(
                center: location.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            )
            mapRegionUpdateId = UUID()
        }
    }

    private func updateZoomLevel(from region: MKCoordinateRegion) {
        let delta = region.span.latitudeDelta

        let newZoomLevel: ZoomLevel
        if delta > 0.1 {
            newZoomLevel = .far
        } else if delta > 0.01 {
            newZoomLevel = .medium
        } else if delta > 0.005 {
            newZoomLevel = .close
        } else {
            newZoomLevel = .veryClose
        }

        if newZoomLevel != currentZoomLevel {
            currentZoomLevel = newZoomLevel
            print("Zoom level changed to: \(currentZoomLevel)")
        }
    }

    /// Get tap tolerance based on zoom level (larger tolerance when zoomed out)
    private func getToleranceForZoom() -> Double {
        switch currentZoomLevel {
        case .far:
            return 100.0
        case .medium:
            return 75.0
        case .close:
            return 50.0
        case .veryClose:
            return 25.0
        }
    }
}

// MARK: - MapView (View Layer with Tile Overlay)

struct MapView: View {
    @StateObject private var viewModel = MapViewModel()

    var body: some View {
        ZStack {
            // Use TileMapView for tile-based rendering
            TileMapView(
                region: $viewModel.region,
                mapRegionUpdateId: viewModel.mapRegionUpdateId,
                selectedTrail: viewModel.selectedTrail,
                onTrailTap: { coordinate in
                    Task {
                        await viewModel.selectTrailAtPoint(coordinate: coordinate)
                    }
                },
                onRegionChange: { newRegion in
                    viewModel.onRegionChange(newRegion)
                },
                userLocation: viewModel.currentLocation,
                tileServerURL: viewModel.getTileServerURL(),
                showTrails: viewModel.showTrails,
                showRides: viewModel.showRides,
                userTrackingMode: $viewModel.userTrackingMode
            )
            .ignoresSafeArea()

            // Controls Overlay
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        // Location Tracking Button
                        Button {
                            withAnimation {
                                if viewModel.userTrackingMode == MLNUserTrackingMode.none {
                                    viewModel.userTrackingMode = MLNUserTrackingMode.follow
                                } else if viewModel.userTrackingMode == MLNUserTrackingMode.follow {
                                    viewModel.userTrackingMode = MLNUserTrackingMode.followWithHeading
                                } else {
                                    viewModel.userTrackingMode = MLNUserTrackingMode.none
                                }
                            }
                        } label: {
                            Image(systemName: viewModel.userTrackingMode == MLNUserTrackingMode.followWithHeading ? "location.north.line.fill" : (viewModel.userTrackingMode == MLNUserTrackingMode.follow ? "location.fill" : "location"))
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(viewModel.userTrackingMode != MLNUserTrackingMode.none ? .blue : .primary)
                                .frame(width: 44, height: 44)
                                .background(.ultraThinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(.white.opacity(0.25), lineWidth: 1)
                                )
                        }

                        // Layer toggle controls
                        VStack(spacing: 8) {
                            LayerToggleButton(
                                isOn: $viewModel.showTrails,
                                icon: "point.topright.arrow.triangle.backward.to.point.bottomleft.scurvepath",
                                label: "Trails",
                                color: .green
                            )
                            LayerToggleButton(
                                isOn: $viewModel.showRides,
                                icon: "bicycle",
                                label: "Rides",
                                color: .blue
                            )
                        }
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(.ultraThinMaterial)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(.white.opacity(0.25), lineWidth: 1)
                        )
                    }
                    .padding(.trailing, 12)
                    .padding(.bottom, 20)
                }
            }

            // Loading indicator when selecting trail
            if viewModel.isLoadingTrail {
                VStack {
                    Spacer()
                    HStack(spacing: 12) {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .primary))
                        Text("Finding trail...")
                            .foregroundColor(.primary)
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(.ultraThinMaterial)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(.white.opacity(0.25), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                    .padding(.bottom, 100)
                }
            }
            
            // Tile loading indicator
            if viewModel.isTilesLoading {
                VStack {
                    HStack(spacing: 12) {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .primary))
                            .scaleEffect(0.8)
                        Text("Loading trails...")
                            .foregroundColor(.primary)
                            .font(.system(size: 14, weight: .medium))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(.ultraThinMaterial)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(.white.opacity(0.25), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 3)
                    .padding(.top, 20) // Position it below the layer controls
                    
                    Spacer()
                }
            }
        }
        .onAppear {
            viewModel.onAppear()
        }
        .onDisappear {
            viewModel.onDisappear()
        }
        .sheet(item: $viewModel.selectedTrail) { trail in
            TrailDetailSheet(trail: trail)
                .presentationBackgroundInteraction(.enabled)
        }
    }
}

// MARK: - TrailDetailSheet

struct TrailDetailSheet: View {
    let trail: Trail
    @Environment(\.dismiss) private var dismiss

    private var trailLength: Double {
        let coords = trail.locationCoordinates
        guard coords.count >= 2 else { return 0 }

        var totalDistance: Double = 0
        for i in 1..<coords.count {
            let loc1 = CLLocation(latitude: coords[i-1].latitude, longitude: coords[i-1].longitude)
            let loc2 = CLLocation(latitude: coords[i].latitude, longitude: coords[i].longitude)
            totalDistance += loc1.distance(from: loc2)
        }
        return totalDistance
    }

    private var formattedLength: String {
        if trailLength >= 1000 {
            return String(format: "%.1f km", trailLength / 1000)
        } else {
            return String(format: "%.0f m", trailLength)
        }
    }

    private func difficultyColor(for difficulty: TrailDifficulty) -> Color {
        switch difficulty {
            case .easy: return .green
            case .intermediate: return .yellow
            case .hard: return .red
            case .extreme: return .black
            case .unknown: return .gray
        }
    }

    private func styleIcon(for style: TrailStyle) -> String {
        switch style {
        case .downhill: return "arrow.down.right"
        case .crossCountry: return "figure.outdoor.cycle"
        case .enduro: return "mountain.2"
        case .freeride: return "wind"
        case .trail: return "point.topright.arrow.triangle.backward.to.point.bottomleft.scurvepath"
        case .unknown: return "questionmark"
        }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header with name
                    Text(trail.name)
                        .font(.title)
                        .fontWeight(.bold)
                        .padding(.horizontal)

                    // Badges row
                    HStack(spacing: 12) {
                        // Difficulty badge
                        let displayDifficulty = TrailDifficulty.from(Int((trail.averageDifficulty ?? 0).rounded()))
                        HStack(spacing: 6) {
                            Circle()
                                .fill(difficultyColor(for: displayDifficulty))
                                .frame(width: 10, height: 10)
                            Text(displayDifficulty.rawValue)
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(difficultyColor(for: displayDifficulty).opacity(0.15))
                        .foregroundColor(difficultyColor(for: displayDifficulty))
                        .cornerRadius(20)

                        // Style badge
                        HStack(spacing: 6) {
                            Image(systemName: styleIcon(for: trail.styleType))
                                .font(.caption)
                            Text(trail.styleType.displayName)
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.accentColor.opacity(0.15))
                        .foregroundColor(.accentColor)
                        .cornerRadius(20)
                    }
                    .padding(.horizontal)

                    // Image Carousel
                    if let images = trail.imageUrls, !images.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(images, id: \.self) { urlString in
                                    if let url = URL(string: urlString) {
                                        AsyncImage(url: url) { image in
                                            image
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                        } placeholder: {
                                            ProgressView()
                                                .frame(width: 120, height: 120)
                                                .background(Color(.systemGray6))
                                        }
                                        .frame(width: 120, height: 120)
                                        .clipped()
                                        .cornerRadius(12)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }

                    // Stats cards
                    HStack(spacing: 12) {
                        TrailStatCard(
                            icon: "ruler",
                            title: "Length",
                            value: formattedLength
                        )

                        TrailStatCard(
                            icon: "person.2.fill",
                            title: "Riders",
                            value: "\(trail.riddenBy.count)"
                        )

                        TrailStatCard(
                            icon: "bicycle",
                            title: "Rides",
                            value: "\(trail.rideCount)"
                        )

                        if let rating = trail.averageRating {
                            TrailStatCard(
                                icon: "star.fill",
                                title: "Rating",
                                value: String(format: "%.1f", rating)
                            )
                        }
                    }
                    .padding(.horizontal)
                    
                    // Trail Metrics
                    VStack(alignment: .leading, spacing: 12) {
                        MetricSliderRow(title: "Difficulty", value: trail.averageDifficulty ?? 0.0, icon: "flag.fill")
                        MetricSliderRow(title: "Flowiness", value: trail.averageFlowiness ?? 0.0, icon: "water.waves")
                        MetricSliderRow(title: "Roughness", value: trail.averageRoughness ?? 0.0, icon: "mountain.2.fill")
                        MetricSliderRow(title: "Speedyness", value: trail.averageSpeedyness ?? 0.0, icon: "bolt.fill")
                        MetricSliderRow(title: "Crowdiness", value: trail.averageCrowdiness ?? 0.0, icon: "person.3.fill")
                        
                        if let hasJumps = trail.hasJumps, hasJumps {
                            HStack {
                                Image(systemName: "arrow.up.right.circle.fill")
                                    .foregroundColor(.orange)
                                Text("Features Jumps")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .padding(.horizontal)

                    // Description
                    if !trail.description.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("About")
                                .font(.headline)
                            Text(trail.description)
                                .font(.body)
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // View Leaderboard button
                    NavigationLink(destination: LeaderBoardTrailView(
                        trailId: trail.id.uuidString,
                        trailName: trail.name
                    )) {
                        HStack {
                            Image(systemName: "trophy.fill")
                                .foregroundColor(.yellow)
                            Text("View Leaderboard")
                                .fontWeight(.semibold)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .foregroundColor(.primary)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal)

                    Spacer(minLength: 20)
                }
                .padding(.top)
            }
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

// MARK: - Trail Stat Card

struct TrailStatCard: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.accentColor)

            Text(value)
                .font(.headline)
                .fontWeight(.bold)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - Metric Slider Row

struct MetricSliderRow: View {
    let title: String
    let value: Double
    let icon: String
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text(String(format: "%.1f", value))
                    .font(.caption)
                    .fontWeight(.bold)
            }
            
            Slider(value: .constant(value), in: 0...10)
                .accentColor(valueColor(for: value))
                .disabled(true)
                .controlSize(.mini)
        }
    }
    
    private func valueColor(for value: Double) -> Color {
        switch value {
        case 0..<2: return .blue
        case 2..<4: return .green
        default: return .orange
        }
    }
}

// MARK: - Layer Toggle Button

struct LayerToggleButton: View {
    @Binding var isOn: Bool
    let icon: String
    let label: String
    let color: Color

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                Text(label)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .foregroundColor(isOn ? color : .secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isOn ? color.opacity(0.2) : Color.clear)
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - HeatmapRideProcessor (Utility for lightweight heatmap data)
// Kept for potential future use with ride overlays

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
        for coord in coords {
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
