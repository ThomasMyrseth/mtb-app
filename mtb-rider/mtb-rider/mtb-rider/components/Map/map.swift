//
//  map.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 08/10/2025.
//

import SwiftUI
import MapKit

struct MapView: View {
    @StateObject private var locationManager = NewLocationManager.shared
    private let mapService = MapService.shared
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var currentBounds: MKMapRect?
    @State private var trails :[Trail] = []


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
                // Draw trail polyline
                if let firstCoord = trail.coordinates.first {
                    let clCoordinate :CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: firstCoord.latitude, longitude: firstCoord.longitude)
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
                    }
                }

                // Draw trail path
                MapPolyline(coordinates: trails.locationCoordinates)
                .stroke(.blue, lineWidth: getLineWidthBasedOnPopularity(trail: trail))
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
                    let nearbyTrails :NearbyTrailsResponse = try await mapService.getNearbyTrails()
                    let trails = nearbyTrails.trails
                    await MainActor.run {
                        self.trails = trails
                    }
                } catch {
                    print("Error finding trails: \(error)")
                }
            }
        }
        .onMapCameraChange { context in
            currentBounds = context.rect

            // Print bounds for debugging - you can replace this with your data fetch logic
            print("Camera bounds changed:")
            //print("  - Center: \(context.region.center.latitude), \(context.region.center.longitude)")
            //print("  - Span: \(context.region.span.latitudeDelta)° lat, \(context.region.span.longitudeDelta)° lon")
            //print("  - Rect origin: \(context.rect.origin)")
            //print("  - Rect size: \(context.rect.size)")

            // You can use context.rect to fetch data for the visible area
            fetchDataForBounds(context.rect)
        }
    }

    private func fetchDataForBounds(_ bounds: MKMapRect) {
        print("fetching nearby trails...")
        Task {
            do {
                let nearbyTrails :NearbyTrailsResponse = try await mapService.getNearbyTrails()
                trails = nearbyTrails.trails
                await MainActor.run {
                    nearbyTrails = trails
                }
            } catch {
                print("Error finding trails: \(error)")
            }
        }
    }
    
    private func getLineWidthBasedOnPopularity(trail: Trail) -> CGFloat {
        let riddenByCount = trail.riddenBy.count

        if riddenByCount < 5 {
            return 2.0
        } else if riddenByCount < 10 {
            return 3.0
        } else if riddenByCount < 30 {
            return 3.0
        } else if riddenByCount < 50 {
            return 4.0
        } else {
            return 5.0
        }
    }
}
