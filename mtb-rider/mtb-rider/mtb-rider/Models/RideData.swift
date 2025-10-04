import Foundation
import CoreLocation
import CoreMotion

struct RideData: Codable, Identifiable, Equatable {
    let id: UUID
    let rideId: UUID
    let createdAt :Date
    let altitude :Double
    let latitude: Double
    let longitude: Double
    let timestamp: Date
    
    let accuracy: Double?
    let altitudeAccuracy: Double?
    let heading: Double?
    let speed: Double?
    let trueHeading: Double?
    let headingAccuracy: Double?
    let accelerationX: Double?
    let accelerationY: Double?
    let accelerationZ: Double?
    let horizontalAccuracy: Double?
    let verticalAccuracy: Double?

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
        case trueHeading = "true_heading"
        case headingAccuracy = "heading_accuracy"
        case accelerationX = "acceleration_x"
        case accelerationY = "acceleration_y"
        case accelerationZ = "acceleration_z"
        case horizontalAccuracy = "horizontal_accuracy"
        case verticalAccuracy = "vertical_accuracy"
    }
    
    // Custom decoder to handle timestamps that come as either strings or doubles
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(String.self, forKey: .id)
        rideId = try container.decode(String.self, forKey: .rideId)
        latitude = try container.decode(Double.self, forKey: .latitude)
        longitude = try container.decode(Double.self, forKey: .longitude)
        altitude = try container.decodeIfPresent(Double.self, forKey: .altitude)
        accuracy = try container.decodeIfPresent(Double.self, forKey: .accuracy)
        altitudeAccuracy = try container.decodeIfPresent(Double.self, forKey: .altitudeAccuracy)
        heading = try container.decodeIfPresent(Double.self, forKey: .heading)
        speed = try container.decodeIfPresent(Double.self, forKey: .speed)
        trueHeading = try container.decodeIfPresent(Double.self, forKey: .trueHeading)
        headingAccuracy = try container.decodeIfPresent(Double.self, forKey: .headingAccuracy)
        accelerationX = try container.decodeIfPresent(Double.self, forKey: .accelerationX)
        accelerationY = try container.decodeIfPresent(Double.self, forKey: .accelerationY)
        accelerationZ = try container.decodeIfPresent(Double.self, forKey: .accelerationZ)
        horizontalAccuracy = try container.decodeIfPresent(Double.self, forKey: .horizontalAccuracy)
        verticalAccuracy = try container.decodeIfPresent(Double.self, forKey: .verticalAccuracy)
        
        // Handle timestamp - could be string or double
        if let timestampString = try? container.decode(String.self, forKey: .timestamp) {
            // Try to parse as ISO8601 date first
            let formatter = ISO8601DateFormatter()
            if let date = formatter.date(from: timestampString) {
                timestamp = date.timeIntervalSince1970
            } else if let timestampDouble = Double(timestampString) {
                // If not ISO8601, try parsing as string representation of double
                timestamp = timestampDouble
            } else {
                // Fallback to current time if parsing fails
                timestamp = Date().timeIntervalSince1970
            }
        } else if let timestampDouble = try? container.decode(Double.self, forKey: .timestamp) {
            timestamp = timestampDouble
        } else {
            // Fallback to current time if neither format works
            timestamp = Date().timeIntervalSince1970
        }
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
         speed: Double? = nil,
         trueHeading: Double? = nil,
         headingAccuracy: Double? = nil,
         accelerationX: Double? = nil,
         accelerationY: Double? = nil,
         accelerationZ: Double? = nil,
         horizontalAccuracy: Double? = nil,
         verticalAccuracy: Double? = nil) {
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
        self.trueHeading = trueHeading
        self.headingAccuracy = headingAccuracy
        self.accelerationX = accelerationX
        self.accelerationY = accelerationY
        self.accelerationZ = accelerationZ
        self.horizontalAccuracy = horizontalAccuracy
        self.verticalAccuracy = verticalAccuracy
    }

    init(rideId: String, location: CLLocation, heading: CLHeading? = nil, acceleration: CMAcceleration? = nil) {
        self.init(
            rideId: rideId,
            timestamp: location.timestamp.timeIntervalSince1970,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            altitude: location.altitude,
            accuracy: location.horizontalAccuracy,
            altitudeAccuracy: location.verticalAccuracy,
            heading: location.course >= 0 ? location.course : nil,
            speed: location.speed >= 0 ? location.speed : nil,
            trueHeading: heading?.trueHeading >= 0 ? heading?.trueHeading : nil,
            headingAccuracy: heading?.headingAccuracy >= 0 ? heading?.headingAccuracy : nil,
            accelerationX: acceleration?.x,
            accelerationY: acceleration?.y,
            accelerationZ: acceleration?.z,
            horizontalAccuracy: location.horizontalAccuracy,
            verticalAccuracy: location.verticalAccuracy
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
        speed: 5.5,
        trueHeading: 47.0,
        headingAccuracy: 8.0,
        accelerationX: 0.1,
        accelerationY: -0.2,
        accelerationZ: 0.05,
        horizontalAccuracy: 5.0,
        verticalAccuracy: 10.0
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
