//
//  feedMap.swift
//  mtb-rider
//

import SwiftUI
import CoreLocation
import MapLibre

struct FeedMapView: UIViewRepresentable {
    let rideData: [SimplifiedRidePoint]

    func makeUIView(context: Context) -> MLNMapView {
        let isDark = UITraitCollection.current.userInterfaceStyle == .dark
        let styleName = isDark ? "dark" : "liberty"
        let mapView = MLNMapView(
            frame: .zero,
            styleURL: URL(string: "https://tiles.openfreemap.org/styles/\(styleName)")!
        )
        mapView.delegate = context.coordinator
        mapView.attributionButton.isHidden = true
        mapView.logoView.isHidden = true
        mapView.showsUserLocation = true
        return mapView
    }

    func updateUIView(_ mapView: MLNMapView, context: Context) {
        guard mapView.style != nil else { return }
        let coords = rideData.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
        context.coordinator.fitBounds(mapView: mapView, coords: coords)
    }

    func makeCoordinator() -> Coordinator { Coordinator(rideData) }

    class Coordinator: NSObject, MLNMapViewDelegate {
        let rideData: [SimplifiedRidePoint]
        init(_ rideData: [SimplifiedRidePoint]) { self.rideData = rideData }

        func mapView(_ mapView: MLNMapView, didFinishLoading style: MLNStyle) {
            let segments = RideSegmentProcessor.getRideSegmentColor(rideData: rideData)
            guard !segments.isEmpty else { return }

            // .gray is emitted when all speeds are equal (zero variance); cover it so the ride
            // is still visible rather than showing a blank world-view map.
            let zones: [(id: String, color: UIColor, match: Color)] = [
                ("slow",   .systemRed,    .red),
                ("medium", .systemYellow, .yellow),
                ("fast",   .systemGreen,  .green),
                ("gray",   .systemGray,   .gray),
            ]

            for zone in zones {
                let matching = segments.filter { $0.color == zone.match }
                guard !matching.isEmpty else { continue }

                // MLNPolyline requires ≥2 coords; skip degenerate segments from color transitions.
                let polylines = matching.compactMap { seg -> MLNPolylineFeature? in
                    guard seg.coordinates.count >= 2 else { return nil }
                    return MLNPolylineFeature(coordinates: seg.coordinates, count: UInt(seg.coordinates.count))
                }
                guard !polylines.isEmpty else { continue }

                let collection = MLNShapeCollectionFeature(shapes: polylines)
                let source = MLNShapeSource(identifier: "ride-\(zone.id)", shape: collection, options: nil)
                style.addSource(source)

                let layer = MLNLineStyleLayer(identifier: "ride-line-\(zone.id)", source: source)
                layer.lineColor = NSExpression(forConstantValue: zone.color)
                layer.lineWidth = NSExpression(forConstantValue: 3.0)
                layer.lineCap = NSExpression(forConstantValue: "round")
                layer.lineJoin = NSExpression(forConstantValue: "round")
                style.addLayer(layer)
            }

            // Compute bounds from raw rideData so fitBounds works regardless of speed variance.
            let allCoords = rideData.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
            fitBounds(mapView: mapView, coords: allCoords)
        }

        func fitBounds(mapView: MLNMapView, coords: [CLLocationCoordinate2D]) {
            guard !coords.isEmpty else { return }
            let lats = coords.map(\.latitude), lngs = coords.map(\.longitude)
            guard let minLat = lats.min(), let maxLat = lats.max(),
                  let minLng = lngs.min(), let maxLng = lngs.max() else { return }
            mapView.setVisibleCoordinateBounds(
                MLNCoordinateBounds(
                    sw: CLLocationCoordinate2D(latitude: minLat, longitude: minLng),
                    ne: CLLocationCoordinate2D(latitude: maxLat, longitude: maxLng)
                ),
                edgePadding: UIEdgeInsets(top: 24, left: 24, bottom: 24, right: 24),
                animated: false
            )
        }
    }
}
