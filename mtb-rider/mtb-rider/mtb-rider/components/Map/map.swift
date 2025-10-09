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
    @State private var selectedTrail: Trail?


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
            print("Camera bounds changed:")
            //print("  - Center: \(context.region.center.latitude), \(context.region.center.longitude)")
            //print("  - Span: \(context.region.span.latitudeDelta)° lat, \(context.region.span.longitudeDelta)° lon")
            //print("  - Rect origin: \(context.rect.origin)")
            //print("  - Rect size: \(context.rect.size)")

            // You can use context.rect to fetch data for the visible area
            fetchDataForBounds(context.rect)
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
                let nearbyTrails: NearbyTrailsResponse = try await mapService.getNearbyTrails()
                await MainActor.run {
                    self.trails = nearbyTrails.trails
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
