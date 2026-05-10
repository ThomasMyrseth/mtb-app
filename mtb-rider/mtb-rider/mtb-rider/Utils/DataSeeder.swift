import Foundation
import CoreLocation

class DataSeeder {
    static let shared = DataSeeder()

    private let databaseService = DatabaseService.shared

    @MainActor
    func seedPendingRide(title: String = "Synthetic Pending Ride") async throws {
        let rideId = UUID()
        let startTime = Date().addingTimeInterval(-3600) // 1 hour ago
        let endTime = Date()

        let ride = Ride(
            id: rideId.uuidString,
            startTime: startTime,
            endTime: endTime,
            title: title,
            description: "Generated for testing offline/pending upload workflow",
            totalDistance: 1200, // 1.2 km
            status: .completed,
            synced: false,
            images: [],
            isPublic: true,
            topSpeed: 15.0
        )

        try await databaseService.insertRide(ride)

        let centerLat = 59.9139 // Oslo
        let centerLon = 10.7522

        var rideDataPoints: [RideData] = []
        for i in 0..<60 {
            let offset = Double(i) * 0.0001
            let point = RideData(
                rideId: rideId,
                timestamp: startTime.addingTimeInterval(Double(i) * 60),
                latitude: centerLat + offset,
                longitude: centerLon + (offset * 0.5),
                altitude: 100.0 + Double(i),
                accuracy: 5.0,
                speed: 10.0 + Double.random(in: -2...2)
            )
            rideDataPoints.append(point)
        }

        for point in rideDataPoints {
            try await databaseService.insertRideData(point)
        }

        print("✅ Seeded pending ride with ID: \(rideId.uuidString)")
    }

    // MARK: - Bikepark

    /// Seeds a synthetic bikepark ride with three laps on different trails at Tryvann, Oslo.
    /// GPS points are interpolated at ~1 Hz; acceleration values are physics-approximated.
    @MainActor
    func seedBikeparkRide(title: String = "Tryvann Bikepark – 3 Laps") async throws {
        let rideId = UUID()
        let startTime = Date().addingTimeInterval(-5400) // 1.5 hours ago

        // Tryvann Bike Park, Oslo (~59.978°N, 10.670°E)
        // Waypoints: (lat, lon, altitude in metres)
        let lap1: [(Double, Double, Double)] = [
            (59.9782, 10.6710, 512), (59.9770, 10.6718, 485),
            (59.9758, 10.6705, 458), (59.9745, 10.6714, 428),
            (59.9732, 10.6700, 398), (59.9720, 10.6692, 355)
        ]
        let lap2: [(Double, Double, Double)] = [
            (59.9788, 10.6732, 507), (59.9774, 10.6748, 478),
            (59.9762, 10.6742, 448), (59.9750, 10.6758, 418),
            (59.9737, 10.6748, 388), (59.9722, 10.6738, 358)
        ]
        let lap3: [(Double, Double, Double)] = [
            (59.9793, 10.6688, 518), (59.9780, 10.6676, 488),
            (59.9768, 10.6690, 460), (59.9754, 10.6682, 430),
            (59.9741, 10.6698, 400), (59.9726, 10.6714, 362)
        ]

        // Laps spaced 30 min apart to simulate chairlift + rest time
        var allPoints: [RideData] = []
        allPoints += bikeparkLap(rideId: rideId, startTime: startTime,                               waypoints: lap1, lapNumber: 1)
        allPoints += bikeparkLap(rideId: rideId, startTime: startTime.addingTimeInterval(1800),  waypoints: lap2, lapNumber: 2)
        allPoints += bikeparkLap(rideId: rideId, startTime: startTime.addingTimeInterval(3600),  waypoints: lap3, lapNumber: 3)

        let endTime    = allPoints.last?.timestamp ?? Date()
        let topSpeed   = allPoints.compactMap { $0.speed >= 0 ? $0.speed : nil }.max() ?? 0
        let totalDist  = gpsTotalDistance(allPoints)

        let ride = Ride(
            id: rideId.uuidString,
            startTime: startTime,
            endTime: endTime,
            title: title,
            description: "Synthetic bikepark ride at Tryvann, Oslo (3 laps)",
            totalDistance: totalDist,
            status: .completed,
            synced: false,
            images: [],
            isPublic: true,
            topSpeed: topSpeed,
            isBikeparkMode: true,
            laps: 3
        )

        try await databaseService.insertRide(ride)
        for point in allPoints {
            try await databaseService.insertRideData(point)
        }

        print("✅ Seeded bikepark ride \(rideId.uuidString) – \(allPoints.count) pts, 3 laps @ Tryvann")
    }

    // MARK: - Private helpers

    // Generates ~1 Hz GPS + acceleration points along a list of (lat, lon, alt) waypoints.
    // Speed per segment is randomised to approximate a downhill MTB run (25–50 km/h).
    private func bikeparkLap(
        rideId: UUID,
        startTime: Date,
        waypoints: [(Double, Double, Double)],
        lapNumber: Int
    ) -> [RideData] {
        var points: [RideData] = []
        var ts = startTime

        for i in 0..<waypoints.count - 1 {
            let (fromLat, fromLon, fromAlt) = waypoints[i]
            let (toLat,   toLon,   toAlt)   = waypoints[i + 1]

            let dLat = toLat - fromLat
            let dLon = toLon - fromLon
            let mLat = dLat * 111_320
            let mLon = dLon * 111_320 * cos(fromLat * .pi / 180)
            let dist = sqrt(mLat * mLat + mLon * mLon)

            let segSpeed = Double.random(in: 7...14) // m/s ≈ 25–50 km/h
            let steps    = max(4, Int(dist / segSpeed))

            let rawHeading = atan2(mLon, mLat) * 180 / .pi
            let heading    = rawHeading < 0 ? rawHeading + 360 : rawHeading

            // Approximate per-step altitude drop → gravity-driven forward acceleration
            let altDropPerStep = (fromAlt - toAlt) / Double(steps)
            let forwardG = altDropPerStep * 0.1 // rough physics proxy

            for step in 0..<steps {
                let t = Double(step) / Double(steps)
                points.append(RideData(
                    rideId: rideId,
                    timestamp: ts,
                    latitude:          fromLat + dLat * t + Double.random(in: -0.00005...0.00005),
                    longitude:         fromLon + dLon * t + Double.random(in: -0.00005...0.00005),
                    altitude:          fromAlt + (toAlt - fromAlt) * t + Double.random(in: -0.5...0.5),
                    accuracy:          Double.random(in: 3...8),
                    altitudeAccuracy:  Double.random(in: 2...5),
                    heading:           heading + Double.random(in: -15...15),
                    speed:             max(0, segSpeed + Double.random(in: -2...3)),
                    trueHeading:       heading + Double.random(in: -5...5),
                    headingAccuracy:   Double.random(in: 5...15),
                    accelerationX:     Double.random(in: -0.3...0.3),
                    accelerationY:     forwardG + Double.random(in: -0.3...0.3),
                    accelerationZ:     0.98 + Double.random(in: -0.15...0.15), // ~1g down
                    horizontalAccuracy: Double.random(in: 3...8),
                    verticalAccuracy:   Double.random(in: 2...5),
                    lap:               lapNumber
                ))
                ts = ts.addingTimeInterval(1)
            }
        }
        return points
    }

    private func gpsTotalDistance(_ points: [RideData]) -> Double {
        var total = 0.0
        for i in 1..<points.count {
            let a = points[i - 1]
            let b = points[i]
            let dLat = (b.latitude  - a.latitude)  * 111_320
            let dLon = (b.longitude - a.longitude)  * 111_320 * cos(a.latitude * .pi / 180)
            total += sqrt(dLat * dLat + dLon * dLon)
        }
        return total
    }
}
