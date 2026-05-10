//
//  TileMapView.swift
//  mtb-rider
//
//  UIViewRepresentable wrapper for MLNMapView with vector tile support.
//  Replaces the previous MKMapView + MKTileOverlay approach.
//

import SwiftUI
import MapKit
import CoreLocation
import MapLibre

struct TileMapView: UIViewRepresentable {

    @Binding var region: MKCoordinateRegion
    var mapRegionUpdateId: UUID
    var selectedTrail: Trail?
    var onTrailTap: ((CLLocationCoordinate2D) -> Void)?
    var onRegionChange: ((MKCoordinateRegion) -> Void)?
    var userLocation: CLLocation?
    var tileServerURL: String = Constants.BASEURL
    var showTrails: Bool = true
    var showRides: Bool = true
    @Binding var userTrackingMode: MLNUserTrackingMode

    // MARK: - Style URL

    func styleURL(for traits: UITraitCollection) -> URL {
        let name = traits.userInterfaceStyle == .dark ? "dark" : "liberty"
        return URL(string: "https://tiles.openfreemap.org/styles/\(name)")!
    }

    // MARK: - UIViewRepresentable

    func makeUIView(context: Context) -> MLNMapView {
        let mapView = MLNMapView(frame: .zero, styleURL: styleURL(for: UITraitCollection.current))
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = true
        mapView.userTrackingMode = userTrackingMode
        mapView.allowsZooming = true
        mapView.allowsScrolling = true
        mapView.allowsRotating = true
        mapView.allowsTilting = false

        // Set initial camera position
        mapView.setCenter(region.center, zoomLevel: zoomLevel(for: region), animated: false)

        // Store coordinator reference for notification handling
        context.coordinator.mapView = mapView

        // Tap gesture for trail selection
        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleMapTap(_:))
        )
        mapView.addGestureRecognizer(tap)

        return mapView
    }

    func updateUIView(_ mapView: MLNMapView, context: Context) {
        context.coordinator.parent = self  // keep coordinator in sync with current SwiftUI state
        let coordinator = context.coordinator

        // Handle programmatic region update
        if coordinator.lastHandledUpdateId != mapRegionUpdateId {
            coordinator.lastHandledUpdateId = mapRegionUpdateId
            if userTrackingMode == .none {
                mapView.setCenter(region.center, zoomLevel: zoomLevel(for: region), animated: true)
            }
        }

        // Sync tracking mode
        if mapView.userTrackingMode != userTrackingMode {
            mapView.userTrackingMode = userTrackingMode
        }

        // Switch style on theme change
        coordinator.updateStyleIfNeeded(mapView, parent: self)

        // Update layers if style is ready
        if mapView.style != nil {
            coordinator.applyLayerVisibility(mapView)
            coordinator.updateSelectedTrail(in: mapView, trail: selectedTrail)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    // MARK: - Camera / Region Helpers

    func zoomLevel(for region: MKCoordinateRegion) -> Double {
        max(0, min(22, log2(360.0 / region.span.longitudeDelta) - 1))
    }

    func region(from mapView: MLNMapView) -> MKCoordinateRegion {
        let b = mapView.visibleCoordinateBounds
        return MKCoordinateRegion(
            center: mapView.centerCoordinate,
            span: MKCoordinateSpan(
                latitudeDelta: max(0.0001, b.ne.latitude - b.sw.latitude),
                longitudeDelta: max(0.0001, b.ne.longitude - b.sw.longitude)
            )
        )
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, MLNMapViewDelegate {
        var parent: TileMapView
        var lastHandledUpdateId: UUID?
        weak var mapView: MLNMapView?

        private var currentStyleName = ""
        private var currentSelectedTrailId: UUID?
        private var isMapRendering = false

        init(_ parent: TileMapView) {
            self.parent = parent
        }

        // MARK: - Style

        func updateStyleIfNeeded(_ mapView: MLNMapView, parent: TileMapView) {
            let isDark = mapView.traitCollection.userInterfaceStyle == .dark
            let newName = isDark ? "dark" : "liberty"
            guard newName != currentStyleName else { return }
            currentStyleName = newName
            let newURL = URL(string: "https://tiles.openfreemap.org/styles/\(newName)")!
            if mapView.styleURL != newURL {
                mapView.styleURL = newURL  // triggers didFinishLoading → layers re-added
            }
        }

        // MARK: - MLNMapViewDelegate — Style Loading

        func mapView(_ mapView: MLNMapView, didFinishLoading style: MLNStyle) {
            // Trails first (lower z-order), rides on top, selected trail topmost
            addTrailsLines(to: style)
            addRidesLines(to: style)
            addSelectedTrailLayers(to: style)
            applyLayerVisibility(mapView)
            updateSelectedTrail(in: mapView, trail: parent.selectedTrail)
        }

        // MARK: - Layer Setup

        private func addRidesLines(to style: MLNStyle) {
            let source = MLNVectorTileSource(
                identifier: "rides",
                tileURLTemplates: ["\(parent.tileServerURL)/ride/tiles/{z}/{x}/{y}.pbf"],
                options: [
                    .minimumZoomLevel: NSNumber(value: 6),
                    .maximumZoomLevel: NSNumber(value: 18)
                ]
            )
            style.addSource(source)

            // Outer glow — wide, blurred, low opacity. Mimics the Gaussian blur halo
            // from the server-side PNG pipeline. Stacking compounds alpha for popularity density.
            let glow = MLNLineStyleLayer(identifier: "rides-glow", source: source)
            glow.sourceLayerIdentifier = "rides"
            glow.lineColor = NSExpression(forConstantValue: UIColor(red: 0.0, green: 0.85, blue: 1.0, alpha: 1.0))
            glow.lineWidth = NSExpression(mglJSONObject: [
                "interpolate", ["linear"], ["zoom"],
                10, 10, 13, 14, 15, 18, 18, 22
            ] as [Any])
            glow.lineOpacity = NSExpression(forConstantValue: 0.15)
            glow.lineBlur = NSExpression(forConstantValue: 6.0)
            glow.lineCap = NSExpression(forConstantValue: "round")
            glow.lineJoin = NSExpression(forConstantValue: "round")
            style.addLayer(glow)

            // Core — narrow, crisp, brighter. The bright white-cyan center.
            let core = MLNLineStyleLayer(identifier: "rides-heat", source: source)
            core.sourceLayerIdentifier = "rides"
            core.lineColor = NSExpression(forConstantValue: UIColor(red: 0.2, green: 0.95, blue: 1.0, alpha: 1.0))
            core.lineWidth = NSExpression(mglJSONObject: [
                "interpolate", ["linear"], ["zoom"],
                10, 4, 13, 6, 15, 8, 18, 10
            ] as [Any])
            core.lineOpacity = NSExpression(forConstantValue: 0.1)
            core.lineBlur = NSExpression(forConstantValue: 1.0)
            core.lineCap = NSExpression(forConstantValue: "round")
            core.lineJoin = NSExpression(forConstantValue: "round")
            style.addLayer(core)
        }

        private func addTrailsLines(to style: MLNStyle) {
            let source = MLNVectorTileSource(
                identifier: "trails",
                tileURLTemplates: ["\(parent.tileServerURL)/trails/tiles/{z}/{x}/{y}.pbf"],
                options: [
                    .minimumZoomLevel: NSNumber(value: 6),
                    .maximumZoomLevel: NSNumber(value: 18)
                ]
            )
            style.addSource(source)

            // White outline (slightly wider, drawn first so it sits beneath the color line)
            let outline = MLNLineStyleLayer(identifier: "trails-outline", source: source)
            outline.sourceLayerIdentifier = "trails"
            outline.lineColor = NSExpression(forConstantValue: UIColor.white.withAlphaComponent(0.6))
            outline.lineWidth = NSExpression(mglJSONObject: [
                "interpolate", ["linear"], ["zoom"],
                10, 4, 13, 5, 15, 7, 18, 9
            ] as [Any])
            outline.lineCap = NSExpression(forConstantValue: "round")
            outline.lineJoin = NSExpression(forConstantValue: "round")
            style.addLayer(outline)

            // Difficulty-colored main line
            let line = MLNLineStyleLayer(identifier: "trails-line", source: source)
            line.sourceLayerIdentifier = "trails"
            line.lineColor = NSExpression(mglJSONObject: [
                "match", ["get", "difficulty"],
                "easy",     "#4CAF50",
                "moderate", "#FFC107",
                "hard",     "#F44336",
                "expert",   "#8B0000",
                            "#4285F4"   // unknown / default
            ] as [Any])
            line.lineWidth = NSExpression(mglJSONObject: [
                "interpolate", ["linear"], ["zoom"],
                10, 2, 13, 3, 15, 4, 18, 5
            ] as [Any])
            line.lineOpacity = NSExpression(forConstantValue: 0.85)
            line.lineCap = NSExpression(forConstantValue: "round")
            line.lineJoin = NSExpression(forConstantValue: "round")
            style.addLayer(line)
        }

        private func addSelectedTrailLayers(to style: MLNStyle) {
            let source = MLNShapeSource(identifier: "selected-trail", shape: nil, options: nil)
            style.addSource(source)

            let outline = MLNLineStyleLayer(identifier: "selected-trail-outline", source: source)
            outline.lineColor = NSExpression(forConstantValue: UIColor.white)
            outline.lineWidth = NSExpression(forConstantValue: 10)
            outline.lineCap = NSExpression(forConstantValue: "round")
            outline.lineJoin = NSExpression(forConstantValue: "round")
            style.addLayer(outline)

            let main = MLNLineStyleLayer(identifier: "selected-trail-main", source: source)
            main.lineColor = NSExpression(forConstantValue: UIColor(red: 0.29, green: 0.56, blue: 0.89, alpha: 1.0))
            main.lineWidth = NSExpression(forConstantValue: 6)
            main.lineCap = NSExpression(forConstantValue: "round")
            main.lineJoin = NSExpression(forConstantValue: "round")
            style.addLayer(main)
        }

        // MARK: - Layer State

        func applyLayerVisibility(_ mapView: MLNMapView) {
            guard let style = mapView.style else { return }
            ["trails-outline", "trails-line"].forEach { id in
                style.layer(withIdentifier: id)?.isVisible = parent.showTrails
            }
            ["rides-glow", "rides-heat"].forEach { id in
                style.layer(withIdentifier: id)?.isVisible = parent.showRides
            }
        }

        func updateSelectedTrail(in mapView: MLNMapView, trail: Trail?) {
            guard let source = mapView.style?.source(withIdentifier: "selected-trail") as? MLNShapeSource else { return }
            let newId = trail?.id
            guard newId != currentSelectedTrailId else { return }
            currentSelectedTrailId = newId

            if let trail = trail {
                let coords = trail.locationCoordinates
                guard coords.count >= 2 else { source.shape = nil; return }
                source.shape = MLNPolyline(coordinates: coords, count: UInt(coords.count))
            } else {
                source.shape = nil
            }
        }

        // MARK: - Camera Delegate

        func mapView(_ mapView: MLNMapView, regionWillChangeWith reason: MLNCameraChangeReason, animated: Bool) {
            // Drop tracking when the user physically interacts with the map
            let gestureReasons: MLNCameraChangeReason = [
                .gesturePan, .gesturePinch, .gestureRotate, .gestureZoomIn, .gestureZoomOut, .gestureTilt
            ]
            if !reason.intersection(gestureReasons).isEmpty, parent.userTrackingMode != .none {
                DispatchQueue.main.async { self.parent.userTrackingMode = .none }
            }
        }

        func mapView(_ mapView: MLNMapView, regionDidChangeWith reason: MLNCameraChangeReason, animated: Bool) {
            DispatchQueue.main.async {
                self.parent.region = self.parent.region(from: mapView)
                self.parent.onRegionChange?(self.parent.region)
            }
        }

        func mapView(_ mapView: MLNMapView, didChange mode: MLNUserTrackingMode, animated: Bool) {
            DispatchQueue.main.async {
                if self.parent.userTrackingMode != mode {
                    self.parent.userTrackingMode = mode
                }
            }
        }

        // MARK: - Loading State

        func mapViewWillStartRenderingMap(_ mapView: MLNMapView) {
            guard !isMapRendering else { return }
            isMapRendering = true
            Task { @MainActor in TileLoadingManager.shared.increment() }
        }

        func mapViewDidBecomeIdle(_ mapView: MLNMapView) {
            guard isMapRendering else { return }
            isMapRendering = false
            Task { @MainActor in TileLoadingManager.shared.decrement() }
        }

        // MARK: - Tap Handling

        @objc func handleMapTap(_ gesture: UITapGestureRecognizer) {
            guard let mapView = gesture.view as? MLNMapView else { return }
            let point = gesture.location(in: mapView)
            let coordinate = mapView.convert(point, toCoordinateFrom: mapView)
            parent.onTrailTap?(coordinate)
        }
    }
}

// MARK: - Preview

#Preview {
    TileMapView(
        region: .constant(MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 59.91, longitude: 10.75),
            span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
        )),
        mapRegionUpdateId: UUID(),
        selectedTrail: nil,
        onTrailTap: { coord in
            print("Tapped at: \(coord.latitude), \(coord.longitude)")
        },
        userTrackingMode: .constant(.none)
    )
}
