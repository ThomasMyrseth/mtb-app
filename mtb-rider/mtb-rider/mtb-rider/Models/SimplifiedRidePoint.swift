import Foundation

struct SimplifiedRidePoint: Codable {
    let latitude: Double
    let longitude: Double
    let altitude: Double
    let speed: Double
    let heartRate: Double?
    let timestamp: Date

    enum CodingKeys: String, CodingKey {
        case latitude, longitude, altitude, speed, timestamp
        case heartRate = "heart_rate"
    }
}
