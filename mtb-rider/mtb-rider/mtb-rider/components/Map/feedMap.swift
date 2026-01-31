//
//  feedMap.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 23/10/2025.
//

import SwiftUI
import MapKit
import CoreLocation

struct FeedMapView: View {
    let rideData: [RideData]

    var body: some View {
        let segments = RideSegmentProcessor.getRideSegmentColor(rideData: rideData)
        let bounds = calculateBounds(rideData: rideData)

        Map(initialPosition: .region(bounds)) {
            // Display colored polylines marking rideData (optimized - grouped by color)
            ForEach(segments) { segment in
                MapPolyline(coordinates: segment.coordinates)
                    .stroke(segment.color, lineWidth: 3.0)
            }
        }
        .mapStyle(.standard)
    }

    private func calculateBounds(rideData: [RideData]) -> MKCoordinateRegion {
        guard !rideData.isEmpty else {
            return MKCoordinateRegion()
        }

        var northLatitude: CLLocationDegrees = -90.0
        var southLatitude: CLLocationDegrees = 90.0
        var eastLongitude: CLLocationDegrees = -180.0
        var westLongitude: CLLocationDegrees = 180.0

        for rideDataPoint in rideData {
            let latitude = rideDataPoint.latitude
            let longitude = rideDataPoint.longitude

            if latitude > northLatitude {
                northLatitude = latitude
            }
            if latitude < southLatitude {
                southLatitude = latitude
            }

            if longitude > eastLongitude {
                eastLongitude = longitude
            }
            if longitude < westLongitude {
                westLongitude = longitude
            }
        }

        return MKCoordinateRegion(
            coordinates: [
                CLLocationCoordinate2D(latitude: northLatitude, longitude: eastLongitude),
                CLLocationCoordinate2D(latitude: southLatitude, longitude: westLongitude)
            ]
        )
    }
}
