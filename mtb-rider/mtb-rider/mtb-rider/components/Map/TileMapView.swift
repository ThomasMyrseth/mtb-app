//
//  TileMapView.swift
//  mtb-rider
//
//  UIViewRepresentable wrapper for MKMapView with tile overlay support.
//  Replaces SwiftUI Map which doesn't support MKTileOverlay.
//

import SwiftUI
import MapKit
import CoreLocation
import UIKit

/// UIViewRepresentable wrapper for MKMapView with tile overlay support
struct TileMapView: UIViewRepresentable {

    /// Binding to the map region
    @Binding var region: MKCoordinateRegion
    
    /// Trigger ID for programmed camera moves
    var mapRegionUpdateId: UUID
    
    /// Currently selected trail (shown as polyline overlay)
    var selectedTrail: Trail?

    /// Callback when user taps on the map (provides coordinate)
    var onTrailTap: ((CLLocationCoordinate2D) -> Void)?

    /// Callback when map region changes
    var onRegionChange: ((MKCoordinateRegion) -> Void)?

    /// Current user location (for annotation)
    var userLocation: CLLocation?

    /// Base URL for the tile server
    var tileServerURL: String = Constants.BASEURL

    /// Whether to show trail tiles
    var showTrails: Bool = true

    /// Whether to show ride tiles
    var showRides: Bool = true

    /// Current tracking mode
    @Binding var userTrackingMode: MKUserTrackingMode

    // MARK: - UIViewRepresentable

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator

        // Configure map
        mapView.userTrackingMode = userTrackingMode
        mapView.showsUserLocation = true  // Show the blue dot without tracking
        mapView.showsCompass = true
        mapView.showsScale = true
        mapView.mapType = .standard

        // Add tile overlays based on initial visibility
        if showTrails {
            let trailTileOverlay = TrailTileOverlay(baseURL: tileServerURL)
            mapView.addOverlay(trailTileOverlay, level: .aboveRoads)
        }

        if showRides {
            let rideTileOverlay = RideTileOverlay(baseURL: tileServerURL)
            mapView.addOverlay(rideTileOverlay, level: .aboveRoads)
        }

        // Add tap gesture recognizer for trail selection
        let tapGesture = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleMapTap(_:))
        )
        mapView.addGestureRecognizer(tapGesture)

        // Set initial region (always set it, whether tracking or not)
        mapView.setRegion(region, animated: false)
        
        // Store reference in coordinator for notification handling
          context.coordinator.mapView = mapView
                                                                                                               
        // Listen for cache invalidation to reload tile renderers
        NotificationCenter.default.addObserver(
            forName: .invalidateAllCaches,
            object: nil,
            queue: .main
        ) { [weak mapView] _ in
            guard let mapView = mapView else { return }

            let tiles = mapView.overlays.compactMap { $0 as? MKTileOverlay }
            mapView.removeOverlays(tiles)

            // Bump version on trail overlays to bust URL cache
            for tile in tiles {
                if let trailTile = tile as? TrailTileOverlay {
                    trailTile.tileVersion = UUID().uuidString
                }
            }

            // Re-add (recreates renderer + forces fresh tile requests)
            tiles.forEach { mapView.addOverlay($0, level: .aboveRoads) }
        }

        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        // Update region if explicitly requested by ViewModel
        if context.coordinator.lastHandledUpdateId != mapRegionUpdateId {
            context.coordinator.lastHandledUpdateId = mapRegionUpdateId
            
            // Only force region when we're not natively tracking user
            if userTrackingMode == .none {
                mapView.setRegion(region, animated: true)
            }
        }
        
        // Update tracking mode if changed
        if mapView.userTrackingMode != userTrackingMode {
            mapView.userTrackingMode = userTrackingMode
        }

        // Update tile overlay visibility
        updateTileOverlays(mapView)

        // Update selected trail overlay
        updateSelectedTrailOverlay(mapView, context: context)
    }

    private func updateTileOverlays(_ mapView: MKMapView) {
        // Check current state of overlays
        let hasTrailOverlay = mapView.overlays.contains { $0 is TrailTileOverlay }
        let hasRideOverlay = mapView.overlays.contains { $0 is RideTileOverlay }

        // Add/remove trail overlay
        if showTrails && !hasTrailOverlay {
            let trailTileOverlay = TrailTileOverlay(baseURL: tileServerURL)
            mapView.addOverlay(trailTileOverlay, level: .aboveRoads)
        } else if !showTrails && hasTrailOverlay {
            let trailOverlays = mapView.overlays.filter { $0 is TrailTileOverlay }
            mapView.removeOverlays(trailOverlays)
        }

        // Add/remove ride overlay
        if showRides && !hasRideOverlay {
            let rideTileOverlay = RideTileOverlay(baseURL: tileServerURL)
            mapView.addOverlay(rideTileOverlay, level: .aboveRoads)
        } else if !showRides && hasRideOverlay {
            let rideOverlays = mapView.overlays.filter { $0 is RideTileOverlay }
            mapView.removeOverlays(rideOverlays)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    // MARK: - Private Methods

    private func updateSelectedTrailOverlay(_ mapView: MKMapView, context: Context) {
        // Remove existing selected trail overlays
        let existingOverlays = mapView.overlays.filter { overlay in
            if let polyline = overlay as? MKPolyline {
                return polyline.title == "selectedTrail" || polyline.title == "selectedTrailOutline"
            }
            return false
        }
        mapView.removeOverlays(existingOverlays)

        // Add new selected trail overlay if present
        guard let trail = selectedTrail else { return }

        let coordinates = trail.locationCoordinates
        guard coordinates.count >= 2 else { return }

        // Create outline polyline (wider, white)
        let outlinePolyline = MKPolyline(coordinates: coordinates, count: coordinates.count)
        outlinePolyline.title = "selectedTrailOutline"

        // Create main polyline (narrower, accent color)
        let mainPolyline = MKPolyline(coordinates: coordinates, count: coordinates.count)
        mainPolyline.title = "selectedTrail"

        // Add overlays (outline first, then main on top)
        mapView.addOverlay(outlinePolyline, level: .aboveRoads)
        mapView.addOverlay(mainPolyline, level: .aboveRoads)
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: TileMapView
        var isUserInteracting = false
        var lastHandledUpdateId: UUID?
        weak var mapView: MKMapView?

        init(_ parent: TileMapView) {
            self.parent = parent
        }

        // MARK: - Gesture Handling

        @objc func handleMapTap(_ gesture: UITapGestureRecognizer) {
            guard let mapView = gesture.view as? MKMapView else { return }

            let point = gesture.location(in: mapView)
            let coordinate = mapView.convert(point, toCoordinateFrom: mapView)

            // Call the tap handler
            parent.onTrailTap?(coordinate)
        }

        // MARK: - MKMapViewDelegate

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            // Handle tile overlay - use standard MKTileOverlayRenderer
            if let tileOverlay = overlay as? MKTileOverlay {
                print("🗺️ Creating renderer for tile overlay")
                return MKTileOverlayRenderer(overlay: tileOverlay)
            }

            // Handle selected trail outline
            if let polyline = overlay as? MKPolyline, polyline.title == "selectedTrailOutline" {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = .white
                renderer.lineWidth = 10
                renderer.lineCap = .round
                renderer.lineJoin = .round
                return renderer
            }

            // Handle selected trail main line
            if let polyline = overlay as? MKPolyline, polyline.title == "selectedTrail" {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = UIColor(red: 0.29, green: 0.56, blue: 0.89, alpha: 1.0) // Accent color
                renderer.lineWidth = 6
                renderer.lineCap = .round
                renderer.lineJoin = .round
                return renderer
            }

            // Default renderer
            return MKOverlayRenderer(overlay: overlay)
        }

        func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {
            isUserInteracting = true
            
            // If the map view wasn't initiated by a programmatic scan, it's user interaction
            // However, MKMapView doesn't easily distinguish.
            // If tracking was enabled, let MapKit handle it. 
            // If the user starts panning, MapKit will automatically set trackingMode to .none.
        }

        func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) {
            DispatchQueue.main.async {
                if self.parent.userTrackingMode != mode {
                    self.parent.userTrackingMode = mode
                }
            }
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            // Update the binding and sync user interaction flag
            DispatchQueue.main.async {
                self.parent.region = mapView.region
                self.parent.onRegionChange?(mapView.region)
                self.isUserInteracting = false
            }
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            // Use default view for user location
            if annotation is MKUserLocation {
                return nil
            }
            return nil
        }
    }
}

// MARK: - Preview

#Preview {
    TileMapView(
        region: .constant(MKCoordinateRegion(
            center: NewLocationManager.shared.currentLocation?.coordinate ??  CLLocationCoordinate2D(latitude: 59.91, longitude: 10.75),
            span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
        )),
        mapRegionUpdateId: UUID(),
        selectedTrail: nil,
        onTrailTap: { coord in
            print("Tapped at: \(coord.latitude), \(coord.longitude)")
        },
        userTrackingMode: .constant(.follow)
    )
}
