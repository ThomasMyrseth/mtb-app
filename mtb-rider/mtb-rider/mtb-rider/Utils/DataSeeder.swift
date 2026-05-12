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

    // MARK: - Full Day

    /// Generates a rich 5.5-hour bikepark day at Tryvann: 10 laps across 3 trails,
    /// ~16,000 datapoints at 1 Hz with realistic speed profiles, corner G-forces,
    /// impact spikes, and heart rate correlated with effort.
    @MainActor
    func seedFullBikeparkDay(title: String = "Tryvann Full Day – 10 Laps") async throws {
        let rideId  = UUID()
        let dayStart = Date().addingTimeInterval(-5.5 * 3600)

        // ── Trail definitions: ~25 waypoints each (lat, lon, alt) ──────────────
        // All start at the top lift station (~514 m) and finish at base (~350 m).

        let trailGravityLane: [(Double, Double, Double)] = [
            (59.9800, 10.6705, 514), (59.9796, 10.6708, 505), (59.9792, 10.6712, 496),
            (59.9788, 10.6715, 487), (59.9784, 10.6710, 478), (59.9780, 10.6706, 469),
            (59.9776, 10.6702, 460), (59.9772, 10.6698, 451), (59.9768, 10.6703, 442),
            (59.9764, 10.6708, 433), (59.9760, 10.6714, 424), (59.9756, 10.6718, 415),
            (59.9752, 10.6712, 406), (59.9748, 10.6706, 397), (59.9744, 10.6700, 388),
            (59.9740, 10.6695, 379), (59.9736, 10.6700, 370), (59.9732, 10.6706, 363),
            (59.9728, 10.6710, 357), (59.9725, 10.6714, 352), (59.9722, 10.6716, 350)
        ]

        let trailRockGarden: [(Double, Double, Double)] = [
            (59.9800, 10.6705, 514), (59.9797, 10.6718, 506), (59.9793, 10.6728, 497),
            (59.9789, 10.6720, 488), (59.9785, 10.6710, 479), (59.9781, 10.6700, 470),
            (59.9777, 10.6692, 461), (59.9773, 10.6700, 452), (59.9769, 10.6712, 443),
            (59.9765, 10.6722, 434), (59.9761, 10.6715, 425), (59.9757, 10.6705, 416),
            (59.9753, 10.6695, 407), (59.9749, 10.6688, 398), (59.9745, 10.6696, 389),
            (59.9741, 10.6706, 380), (59.9737, 10.6715, 372), (59.9733, 10.6720, 365),
            (59.9729, 10.6714, 358), (59.9726, 10.6712, 353), (59.9722, 10.6716, 350)
        ]

        let trailFlowTrail: [(Double, Double, Double)] = [
            (59.9800, 10.6705, 514), (59.9796, 10.6695, 504), (59.9792, 10.6685, 494),
            (59.9788, 10.6678, 484), (59.9784, 10.6685, 474), (59.9780, 10.6694, 464),
            (59.9776, 10.6700, 454), (59.9772, 10.6694, 444), (59.9768, 10.6685, 434),
            (59.9764, 10.6678, 424), (59.9760, 10.6685, 414), (59.9756, 10.6696, 404),
            (59.9752, 10.6704, 394), (59.9748, 10.6698, 384), (59.9744, 10.6690, 374),
            (59.9740, 10.6698, 365), (59.9736, 10.6706, 358), (59.9732, 10.6712, 353),
            (59.9728, 10.6714, 351), (59.9725, 10.6715, 350), (59.9722, 10.6716, 350)
        ]

        let trails = [trailGravityLane, trailRockGarden, trailFlowTrail]
        let trailNames = ["Gravity Lane", "Rock Garden", "Flow Trail"]
        // Rock Garden has the most roots/impacts; Flow Trail the fewest
        let impactFrequency = [5, 3, 8] // avg steps between impacts (lower = more frequent)

        let liftWaypoints: [(Double, Double, Double)] = [
            (59.9722, 10.6716, 350), (59.9735, 10.6714, 370),
            (59.9750, 10.6710, 395), (59.9765, 10.6707, 425),
            (59.9780, 10.6706, 460), (59.9793, 10.6706, 492),
            (59.9800, 10.6705, 514)
        ]

        var allPoints: [RideData] = []
        var currentTime = dayStart
        var totalDownTime = 0.0
        var totalUpTime   = 0.0
        var nextImpact    = Int.random(in: 3...8)

        for lapIndex in 0..<10 {
            let trailIndex  = lapIndex % 3
            let trail       = trails[trailIndex]
            let lapNumber   = lapIndex + 1
            let avgImpactGap = impactFrequency[trailIndex]
            // Fatigue: max HR target rises from 155 to 172 over 10 laps
            let maxHRTarget = 155.0 + Double(lapIndex) * 1.7
            var currentHR   = lapIndex == 0 ? 95.0 : allPoints.last?.heartRate ?? 90.0

            // ── Descent ────────────────────────────────────────────────────────
            var descentStart = currentTime
            var stepsSinceImpact = 0

            for i in 0..<trail.count - 1 {
                let (fromLat, fromLon, fromAlt) = trail[i]
                let (toLat,   toLon,   toAlt)   = trail[i + 1]

                let dLat = toLat - fromLat
                let dLon = toLon - fromLon
                let mLat = dLat * 111_320
                let mLon = dLon * 111_320 * cos(fromLat * .pi / 180)
                let dist = sqrt(mLat * mLat + mLon * mLon)

                // Flow Trail is fastest, Rock Garden slowest
                let baseSpeed: Double
                switch trailIndex {
                case 1: baseSpeed = Double.random(in: 6...10)   // Rock Garden
                case 2: baseSpeed = Double.random(in: 9...14)   // Flow Trail
                default: baseSpeed = Double.random(in: 8...13)  // Gravity Lane
                }
                let steps = max(4, Int(dist / baseSpeed))

                let rawHeading = atan2(mLon, mLat) * 180 / .pi
                let heading    = rawHeading < 0 ? rawHeading + 360 : rawHeading

                // Detect corner by heading delta from previous segment
                let prevHeading: Double
                if i > 0 {
                    let (pLat, pLon, _) = trail[i - 1]
                    let pdLon = (fromLon - pLon) * 111_320 * cos(pLat * .pi / 180)
                    let pdLat = (fromLat - pLat) * 111_320
                    let ph = atan2(pdLon, pdLat) * 180 / .pi
                    prevHeading = ph < 0 ? ph + 360 : ph
                } else {
                    prevHeading = heading
                }
                var headingDelta = abs(heading - prevHeading)
                if headingDelta > 180 { headingDelta = 360 - headingDelta }
                let isCorner = headingDelta > 20
                let cornerSign: Double = (lapIndex + i) % 2 == 0 ? 1.0 : -1.0

                for step in 0..<steps {
                    let t = Double(step) / Double(steps)
                    // Sin-envelope speed profile: slow–fast–slow within segment
                    let speedEnvelope = sin(.pi * t)
                    let speed = max(0, baseSpeed * (0.6 + 0.4 * speedEnvelope) + Double.random(in: -1...1))

                    // Heart rate: exponential rise toward maxHRTarget, noise ±3
                    let elapsedOnLap = currentTime.timeIntervalSince(descentStart)
                    let hrTarget = 85.0 + (maxHRTarget - 85.0) * (1 - exp(-elapsedOnLap / 30.0))
                    currentHR += (hrTarget - currentHR) * 0.05
                    currentHR += Double.random(in: -3...3)
                    currentHR = min(maxHRTarget + 5, max(70, currentHR))

                    // Accelerometer X: lateral G in corners
                    let accelX: Double
                    if isCorner {
                        accelX = cornerSign * Double.random(in: 0.4...0.85)
                    } else {
                        accelX = Double.random(in: -0.08...0.08)
                    }

                    // Accelerometer Y: forward/back (braking = negative, accel = positive)
                    let accelY: Double
                    if t < 0.25 {
                        accelY = Double.random(in: 0.05...0.25)   // accelerating
                    } else if t > 0.75 {
                        accelY = Double.random(in: -0.35...(-0.05))  // braking
                    } else {
                        accelY = Double.random(in: -0.1...0.15)
                    }

                    // Accelerometer Z: gravity + random trail impacts
                    stepsSinceImpact += 1
                    let accelZ: Double
                    if stepsSinceImpact >= nextImpact {
                        accelZ = Double.random(in: 1.4...2.8)
                        stepsSinceImpact = 0
                        nextImpact = Int.random(in: (avgImpactGap - 1)...(avgImpactGap + 3))
                    } else {
                        accelZ = 0.98 + Double.random(in: -0.08...0.08)
                    }

                    allPoints.append(RideData(
                        rideId:             rideId,
                        timestamp:          currentTime,
                        latitude:           fromLat + dLat * t + Double.random(in: -0.00003...0.00003),
                        longitude:          fromLon + dLon * t + Double.random(in: -0.00003...0.00003),
                        altitude:           fromAlt + (toAlt - fromAlt) * t + Double.random(in: -0.3...0.3),
                        accuracy:           Double.random(in: 3...7),
                        altitudeAccuracy:   Double.random(in: 2...5),
                        heading:            heading + Double.random(in: -10...10),
                        speed:              speed,
                        trueHeading:        heading + Double.random(in: -5...5),
                        headingAccuracy:    Double.random(in: 5...12),
                        accelerationX:      accelX,
                        accelerationY:      accelY,
                        accelerationZ:      accelZ,
                        horizontalAccuracy: Double.random(in: 3...7),
                        verticalAccuracy:   Double.random(in: 2...5),
                        heartRate:          currentHR,
                        lap:                lapNumber
                    ))
                    currentTime = currentTime.addingTimeInterval(1)
                }
            }
            totalDownTime += currentTime.timeIntervalSince(descentStart)

            // ── Chairlift ─────────────────────────────────────────────────────
            // Skip lift after last lap
            guard lapIndex < 9 else { break }

            let liftStart = currentTime
            let liftDuration = Double.random(in: 1200...1320)
            let liftSteps = Int(liftDuration)
            let liftBottomAlt = 350.0
            let liftTopAlt    = 514.0
            var liftHR = currentHR

            for step in 0..<liftSteps {
                let t = Double(step) / Double(liftSteps)
                // Interpolate along the lift cable waypoints
                let wayptProgress = t * Double(liftWaypoints.count - 1)
                let wi = min(Int(wayptProgress), liftWaypoints.count - 2)
                let wt = wayptProgress - Double(wi)
                let (wLat, wLon, _) = liftWaypoints[wi]
                let (nLat, nLon, _) = liftWaypoints[wi + 1]

                let liftAlt = liftBottomAlt + (liftTopAlt - liftBottomAlt) * t
                // HR decays exponentially back toward resting (~85 bpm), τ = 120 s
                let restingHR = 82.0
                liftHR += (restingHR - liftHR) * (1.0 / 120.0)
                liftHR += Double.random(in: -2...2)
                liftHR = max(72, liftHR)

                allPoints.append(RideData(
                    rideId:             rideId,
                    timestamp:          currentTime,
                    latitude:           wLat + (nLat - wLat) * wt + Double.random(in: -0.00002...0.00002),
                    longitude:          wLon + (nLon - wLon) * wt + Double.random(in: -0.00002...0.00002),
                    altitude:           liftAlt + Double.random(in: -0.5...0.5),
                    accuracy:           Double.random(in: 4...9),
                    altitudeAccuracy:   Double.random(in: 3...6),
                    heading:            15.0 + Double.random(in: -5...5),   // roughly north up the lift
                    speed:              2.5 + Double.random(in: -0.2...0.2),
                    trueHeading:        15.0 + Double.random(in: -3...3),
                    headingAccuracy:    Double.random(in: 8...15),
                    accelerationX:      Double.random(in: -0.04...0.04),
                    accelerationY:      Double.random(in: -0.03...0.03),
                    accelerationZ:      0.98 + Double.random(in: -0.05...0.05),
                    horizontalAccuracy: Double.random(in: 4...9),
                    verticalAccuracy:   Double.random(in: 3...6),
                    heartRate:          liftHR,
                    lap:                nil
                ))
                currentTime = currentTime.addingTimeInterval(1)
            }
            currentHR = liftHR
            totalUpTime += currentTime.timeIntervalSince(liftStart)
        }

        // ── Compute Ride metadata ─────────────────────────────────────────────
        let endTime       = allPoints.last?.timestamp ?? Date()
        let topSpeed      = allPoints.compactMap { $0.speed >= 0 ? $0.speed : nil }.max() ?? 0
        let totalDist     = gpsTotalDistance(allPoints)
        let hrValues      = allPoints.compactMap { $0.heartRate }
        let avgHR         = hrValues.isEmpty ? nil : hrValues.reduce(0, +) / Double(hrValues.count)
        let maxHR         = hrValues.max()
        let movingTime    = totalDownTime + totalUpTime
        let kcal          = movingTime * 0.22  // rough MTB proxy

        let ride = Ride(
            id:                  rideId.uuidString,
            startTime:           dayStart,
            endTime:             endTime,
            title:               title,
            description:         "Synthetic full-day bikepark session at Tryvann, Oslo – 10 laps across \(trailNames.joined(separator: ", "))",
            totalDistance:       totalDist,
            status:              .completed,
            synced:              false,
            images:              [],
            isPublic:            true,
            topSpeed:            topSpeed,
            totalAirtime:        0.0,
            timeRidingDown:      totalDownTime,
            timeRidingUp:        totalUpTime,
            movingTime:          movingTime,
            stillTime:           0.0,
            averageHeartRate:    avgHR,
            activeEnergyBurned:  kcal,
            maxHeartRate:        maxHR,
            isBikeparkMode:      true,
            laps:                10
        )

        try await databaseService.insertRide(ride)
        for point in allPoints {
            try await databaseService.insertRideData(point)
        }

        print("✅ Seeded full bikepark day \(rideId.uuidString) – \(allPoints.count) pts, 10 laps @ Tryvann")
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
