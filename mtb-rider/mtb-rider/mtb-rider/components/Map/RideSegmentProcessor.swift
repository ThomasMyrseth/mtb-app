//
//  RideSegmentProcessor.swift
//  mtb-rider
//
//  Processes RideData arrays into colored segments for map rendering.
//

import SwiftUI
import CoreLocation

/// A segment of a ride with a specific color based on speed
struct RideSegment: Identifiable {
    let id: UUID = UUID()
    let coordinates: [CLLocationCoordinate2D]
    let color: Color
}

/// Processes ride data into colored segments for map rendering
enum RideSegmentProcessor {

    /// Process an array of SimplifiedRidePoint into colored segments based on speed
    static func getRideSegmentColor(rideData: [SimplifiedRidePoint]) -> [RideSegment] {
        guard rideData.count > 1 else { return [] }

        // Extract speeds for min/max calculation
        let speeds = rideData.map { $0.speed }
        let minSpeed = speeds.min() ?? 0
        let maxSpeed = speeds.max() ?? 1

        // Build colored segments
        var coloredPoints: [(coordinate: CLLocationCoordinate2D, color: Color)] = []
        for point in rideData {
            let coordinate = CLLocationCoordinate2D(latitude: point.latitude, longitude: point.longitude)
            let color = gradientColor(for: point.speed, minSpeed: minSpeed, maxSpeed: maxSpeed)
            coloredPoints.append((coordinate, color))
        }

        return groupSegmentsByColor(coloredPoints)
    }

    private static func groupSegmentsByColor(_ points: [(coordinate: CLLocationCoordinate2D, color: Color)]) -> [RideSegment] {
        guard !points.isEmpty else { return [] }

        var segments: [RideSegment] = []
        var currentCoordinates: [CLLocationCoordinate2D] = [points[0].coordinate]
        var currentColor = points[0].color

        for i in 1..<points.count {
            let point = points[i]

            if point.color == currentColor {
                currentCoordinates.append(point.coordinate)
            } else {
                segments.append(RideSegment(
                    coordinates: currentCoordinates,
                    color: currentColor
                ))

                // Start new segment, including the last coordinate for continuity
                let lastCoordinate = currentCoordinates.last!
                currentCoordinates = [lastCoordinate, point.coordinate]
                currentColor = point.color
            }
        }

        // Add final segment
        if !currentCoordinates.isEmpty {
            segments.append(RideSegment(
                coordinates: currentCoordinates,
                color: currentColor
            ))
        }

        return segments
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
