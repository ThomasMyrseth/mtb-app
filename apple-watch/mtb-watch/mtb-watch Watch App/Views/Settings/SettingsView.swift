import SwiftUI

struct SettingsView: View {
    @State private var hapticEnabled = true
    @State private var autoStart = false
    @State private var selectedTheme = 0

    @EnvironmentObject var locationManager: LocationManager

    let themes = ["Default", "Dark", "Colorful"]

    private var locationStatusText: String {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            return "Not Determined"
        case .restricted:
            return "Restricted"
        case .denied:
            return "Denied"
        case .authorizedWhenInUse:
            return "When In Use"
        case .authorizedAlways:
            return "Always"
        @unknown default:
            return "Unknown"
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            Text("Settings")
                .font(.headline)
                .foregroundColor(.gray)
            
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .foregroundColor(.blue)
                    Text("Haptics")
                        .font(.caption)
                    Spacer()
                    Toggle("", isOn: $hapticEnabled)
                        .scaleEffect(0.8)
                }
                
                HStack {
                    Image(systemName: "play.circle")
                        .foregroundColor(.green)
                    Text("Auto Start")
                        .font(.caption)
                    Spacer()
                    Toggle("", isOn: $autoStart)
                        .scaleEffect(0.8)
                }
                
                VStack {
                    HStack {
                        Image(systemName: "location")
                            .foregroundColor(.orange)
                        Button("Enable Location Permissions") {
                            locationManager.requestLocationPermission()
                        }
                        .font(.caption)
                    }
                    Text("Status: \(locationStatusText)")
                        .lineLimit(nil)
                        .multilineTextAlignment(.center)
                    Spacer()
                }
            }

        }
        .padding()
    }

    // MARK: - Dev Helpers

    #if DEBUG
    private func seedBikeparkTestRide() {
        let rideId = "bikepark_test_\(Int(Date().timeIntervalSince1970))"
        // Start 1.5 hours ago; laps spaced 30 min apart (simulates chairlift + rest)
        let base = Int(Date().timeIntervalSince1970) - 5400

        // Three trails at Tryvann Bike Park, Oslo (~59.978°N, 10.670°E)
        // Waypoints: (lat, lon, altitude in meters)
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

        var points: [RideData] = []
        points += interpolateLap(rideId: rideId, startTimestamp: base,        waypoints: lap1)
        points += interpolateLap(rideId: rideId, startTimestamp: base + 1800, waypoints: lap2)
        points += interpolateLap(rideId: rideId, startTimestamp: base + 3600, waypoints: lap3)

        do {
            try SQLiteManager.shared.insertRideDataPoints(rideDataPoints: points)
            testAlertMessage = "Seeded \(points.count) GPS points (3 laps @ Tryvann) for ride \(rideId)"
        } catch {
            testAlertMessage = "Insert failed: \(error.localizedDescription)"
        }
        showTestAlert = true
    }

    // Generates ~1 Hz GPS points along a list of (lat, lon, alt) waypoints.
    // Speed is randomised per segment to approximate a downhill MTB run (25–50 km/h).
    // Acceleration data requires a separate schema table — not yet modelled.
    private func interpolateLap(
        rideId: String,
        startTimestamp: Int,
        waypoints: [(Double, Double, Double)]
    ) -> [RideData] {
        var points: [RideData] = []
        var ts = startTimestamp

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

            for step in 0..<steps {
                let t = Double(step) / Double(steps)
                points.append(RideData(
                    id: UUID().uuidString,
                    ride_id: rideId,
                    timestamp: ts,
                    latitude:          fromLat + dLat * t + Double.random(in: -0.00005...0.00005),
                    longitude:         fromLon + dLon * t + Double.random(in: -0.00005...0.00005),
                    altitude:          fromAlt + (toAlt - fromAlt) * t + Double.random(in: -0.5...0.5),
                    accuracy:          Double.random(in: 3...8),
                    altitude_accuracy: Double.random(in: 2...5),
                    heading:           heading + Double.random(in: -15...15),
                    speed:             max(0, segSpeed + Double.random(in: -2...3))
                ))
                ts += 1
            }
        }
        return points
    }
    #endif
}

#Preview {
    SettingsView()
        .environmentObject(LocationManager())
}
