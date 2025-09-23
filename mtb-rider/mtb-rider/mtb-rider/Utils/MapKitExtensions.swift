import MapKit
import CoreLocation

extension CLLocationCoordinate2D: Equatable {
    public static func == (lhs: CLLocationCoordinate2D, rhs: CLLocationCoordinate2D) -> Bool {
        return lhs.latitude == rhs.latitude && lhs.longitude == rhs.longitude
    }
}

extension CLLocation {
    func calculateSpeed(to location: CLLocation) -> CLLocationSpeed {
        let distance = self.distance(from: location)
        let time = location.timestamp.timeIntervalSince(self.timestamp)

        guard time > 0 else { return 0 }
        return distance / time
    }

    func calculateBearing(to location: CLLocation) -> CLLocationDirection {
        let lat1 = self.coordinate.latitude.toRadians()
        let lon1 = self.coordinate.longitude.toRadians()
        let lat2 = location.coordinate.latitude.toRadians()
        let lon2 = location.coordinate.longitude.toRadians()

        let dLon = lon2 - lon1
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)

        let bearing = atan2(y, x).toDegrees()
        return (bearing + 360).truncatingRemainder(dividingBy: 360)
    }
}

extension Double {
    func toRadians() -> Double {
        return self * .pi / 180.0
    }

    func toDegrees() -> Double {
        return self * 180.0 / .pi
    }
}

extension MKCoordinateRegion {
    init(coordinates: [CLLocationCoordinate2D]) {
        guard !coordinates.isEmpty else {
            self = MKCoordinateRegion()
            return
        }

        var minLat = coordinates.first!.latitude
        var maxLat = coordinates.first!.latitude
        var minLon = coordinates.first!.longitude
        var maxLon = coordinates.first!.longitude

        for coordinate in coordinates {
            minLat = min(minLat, coordinate.latitude)
            maxLat = max(maxLat, coordinate.latitude)
            minLon = min(minLon, coordinate.longitude)
            maxLon = max(maxLon, coordinate.longitude)
        }

        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2,
            longitude: (minLon + maxLon) / 2
        )

        let span = MKCoordinateSpan(
            latitudeDelta: (maxLat - minLat) * 1.3, // Add 30% padding
            longitudeDelta: (maxLon - minLon) * 1.3
        )

        self = MKCoordinateRegion(center: center, span: span)
    }
}

class MapUtilities {
    static func calculateTotalDistance(from locations: [CLLocation]) -> CLLocationDistance {
        guard locations.count > 1 else { return 0 }

        var totalDistance: CLLocationDistance = 0

        for i in 1..<locations.count {
            let distance = locations[i-1].distance(from: locations[i])
            // Filter out unrealistic distance jumps (more than 100m between points)
            if distance < 100 {
                totalDistance += distance
            }
        }

        return totalDistance
    }

    static func calculateAverageSpeed(from locations: [CLLocation]) -> CLLocationSpeed {
        guard locations.count > 1 else { return 0 }

        let totalDistance = calculateTotalDistance(from: locations)
        guard let startTime = locations.first?.timestamp,
              let endTime = locations.last?.timestamp else { return 0 }

        let totalTime = endTime.timeIntervalSince(startTime)
        guard totalTime > 0 else { return 0 }

        return totalDistance / totalTime
    }

    static func calculateMaxSpeed(from locations: [CLLocation]) -> CLLocationSpeed {
        guard locations.count > 1 else { return 0 }

        var maxSpeed: CLLocationSpeed = 0

        for i in 1..<locations.count {
            let speed = locations[i-1].calculateSpeed(to: locations[i])
            maxSpeed = max(maxSpeed, speed)
        }

        return maxSpeed
    }

    static func smoothPath(from locations: [CLLocation], windowSize: Int = 3) -> [CLLocation] {
        guard locations.count > windowSize else { return locations }

        var smoothedLocations: [CLLocation] = []

        for i in 0..<locations.count {
            if i < windowSize / 2 || i >= locations.count - windowSize / 2 {
                // Keep edge points as-is
                smoothedLocations.append(locations[i])
            } else {
                // Calculate average position within window
                let startIndex = i - windowSize / 2
                let endIndex = i + windowSize / 2

                var totalLat: Double = 0
                var totalLon: Double = 0
                var totalAlt: Double = 0
                var count = 0

                for j in startIndex...endIndex {
                    totalLat += locations[j].coordinate.latitude
                    totalLon += locations[j].coordinate.longitude
                    totalAlt += locations[j].altitude
                    count += 1
                }

                let avgLat = totalLat / Double(count)
                let avgLon = totalLon / Double(count)
                let avgAlt = totalAlt / Double(count)

                let smoothedLocation = CLLocation(
                    coordinate: CLLocationCoordinate2D(latitude: avgLat, longitude: avgLon),
                    altitude: avgAlt,
                    horizontalAccuracy: locations[i].horizontalAccuracy,
                    verticalAccuracy: locations[i].verticalAccuracy,
                    timestamp: locations[i].timestamp
                )

                smoothedLocations.append(smoothedLocation)
            }
        }

        return smoothedLocations
    }

    static func simplifyPath(from locations: [CLLocation], tolerance: CLLocationDistance = 10.0) -> [CLLocation] {
        guard locations.count > 2 else { return locations }

        return douglasPeucker(points: locations, epsilon: tolerance)
    }

    private static func douglasPeucker(points: [CLLocation], epsilon: CLLocationDistance) -> [CLLocation] {
        guard points.count > 2 else { return points }

        // Find the point with maximum distance from the line between first and last
        var maxDistance: CLLocationDistance = 0
        var maxIndex = 0

        let firstPoint = points.first!
        let lastPoint = points.last!

        for i in 1..<points.count - 1 {
            let distance = perpendicularDistance(point: points[i], lineStart: firstPoint, lineEnd: lastPoint)
            if distance > maxDistance {
                maxDistance = distance
                maxIndex = i
            }
        }

        // If max distance is greater than epsilon, recursively simplify
        if maxDistance > epsilon {
            let leftPoints = Array(points[0...maxIndex])
            let rightPoints = Array(points[maxIndex..<points.count])

            let leftSimplified = douglasPeucker(points: leftPoints, epsilon: epsilon)
            let rightSimplified = douglasPeucker(points: rightPoints, epsilon: epsilon)

            // Remove duplicate point at the join
            return leftSimplified + Array(rightSimplified.dropFirst())
        } else {
            // All points can be approximated by a line between first and last
            return [firstPoint, lastPoint]
        }
    }

    private static func perpendicularDistance(point: CLLocation, lineStart: CLLocation, lineEnd: CLLocation) -> CLLocationDistance {
        let A = lineStart.coordinate.latitude
        let B = lineStart.coordinate.longitude
        let C = lineEnd.coordinate.latitude
        let D = lineEnd.coordinate.longitude
        let P = point.coordinate.latitude
        let Q = point.coordinate.longitude

        let normalLength = sqrt(pow(C - A, 2) + pow(D - B, 2))
        guard normalLength > 0 else { return point.distance(from: lineStart) }

        let distance = abs((C - A) * (B - Q) - (A - P) * (D - B)) / normalLength

        // Convert from coordinate distance to meters (approximate)
        let metersPerDegree = 111000.0 // Approximate meters per degree at equator
        return distance * metersPerDegree
    }
}