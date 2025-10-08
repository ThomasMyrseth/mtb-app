//
//  map.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 08/10/2025.
//

import SwiftUI
import MapKit

struct MapView: View {
    @State private var cameraPosition: MapCameraPosition
    @State private var currentBounds: MKMapRect?

    init() {
        if let currentLocation = NewLocationManager.shared.currentLocation {
            let region = MKCoordinateRegion(
                center: currentLocation.coordinate,
                latitudinalMeters: 200,
                longitudinalMeters: 500
            )
            _cameraPosition = State(initialValue: .region(region))
        } else {
            _cameraPosition = State(initialValue: .automatic)
        }
    }

    var body: some View {
        Map(position: $cameraPosition) {
            if let currentLocation = NewLocationManager.shared.currentLocation {
                Marker("Current Location", systemImage: "mappin", coordinate: currentLocation.coordinate)
            }
        }
        .onMapCameraChange { context in
            currentBounds = context.rect

            // Print bounds for debugging - you can replace this with your data fetch logic
            print("Camera bounds changed:")
            print("  - Center: \(context.region.center.latitude), \(context.region.center.longitude)")
            print("  - Span: \(context.region.span.latitudeDelta)° lat, \(context.region.span.longitudeDelta)° lon")
            print("  - Rect origin: \(context.rect.origin)")
            print("  - Rect size: \(context.rect.size)")

            // You can use context.rect to fetch data for the visible area
            fetchDataForBounds(context.rect)
        }
    }

    private func fetchDataForBounds(_ bounds: MKMapRect) {
        // Implement your data fetching logic here
        // bounds contains the visible map area
    }
}
