import Foundation
import CoreLocation

struct RideData: Codable, Identifiable, Equatable {
    let id: String
    let rideId: String
    let timestamp: TimeInterval
    let latitude: Double
    let longitude: Double
    let altitude: Double?
    let accuracy: Double?
    let altitudeAccuracy: Double?
    let heading: Double?
    let speed: Double?

    enum CodingKeys: String, CodingKey {
        case id
        case rideId = "ride_id"
        case timestamp
        case latitude
        case longitude
        case altitude
        case accuracy
        case altitudeAccuracy = "altitude_accuracy"
        case heading
        case speed
    }

    init(id: String = UUID().uuidString,
         rideId: String,
         timestamp: TimeInterval = Date().timeIntervalSince1970,
         latitude: Double,
         longitude: Double,
         altitude: Double? = nil,
         accuracy: Double? = nil,
         altitudeAccuracy: Double? = nil,
         heading: Double? = nil,
         speed: Double? = nil) {
        self.id = id
        self.rideId = rideId
        self.timestamp = timestamp
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
        self.accuracy = accuracy
        self.altitudeAccuracy = altitudeAccuracy
        self.heading = heading
        self.speed = speed
    }

    init(rideId: String, location: CLLocation) {
        self.init(
            rideId: rideId,
            timestamp: location.timestamp.timeIntervalSince1970,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            altitude: location.altitude,
            accuracy: location.horizontalAccuracy,
            altitudeAccuracy: location.verticalAccuracy,
            heading: location.course >= 0 ? location.course : nil,
            speed: location.speed >= 0 ? location.speed : nil
        )
    }
}

extension RideData {
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation {
        CLLocation(
            coordinate: coordinate,
            altitude: altitude ?? 0,
            horizontalAccuracy: accuracy ?? 0,
            verticalAccuracy: altitudeAccuracy ?? 0,
            course: heading ?? -1,
            speed: speed ?? -1,
            timestamp: Date(timeIntervalSince1970: timestamp)
        )
    }

    var date: Date {
        Date(timeIntervalSince1970: timestamp)
    }

    var formattedSpeed: String {
        guard let speed = speed, speed >= 0 else { return "-- km/h" }
        let kmh = speed * 3.6
        return String(format: "%.1f km/h", kmh)
    }

    var formattedAltitude: String {
        guard let altitude = altitude else { return "-- m" }
        return String(format: "%.0f m", altitude)
    }

    static let sample = RideData(
        rideId: UUID().uuidString,
        latitude: 37.7749,
        longitude: -122.4194,
        altitude: 100.0,
        accuracy: 5.0,
        altitudeAccuracy: 10.0,
        heading: 45.0,
        speed: 5.5
    )
}

struct LocationPoint: Codable {
    let coords: LocationCoords
    let timestamp: TimeInterval

    init(location: CLLocation) {
        self.coords = LocationCoords(location: location)
        self.timestamp = location.timestamp.timeIntervalSince1970
    }
}

struct LocationCoords: Codable {
    let latitude: Double
    let longitude: Double
    let altitude: Double?
    let accuracy: Double
    let altitudeAccuracy: Double?
    let heading: Double?
    let speed: Double?

    init(location: CLLocation) {
        self.latitude = location.coordinate.latitude
        self.longitude = location.coordinate.longitude
        self.altitude = location.altitude
        self.accuracy = location.horizontalAccuracy
        self.altitudeAccuracy = location.verticalAccuracy
        self.heading = location.course >= 0 ? location.course : nil
        self.speed = location.speed >= 0 ? location.speed : nil
    }
}