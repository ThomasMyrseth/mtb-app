import Foundation
import CoreLocation
internal import CoreMotion

struct RideData: Codable, Identifiable, Equatable {
    let id: UUID
    let rideId: UUID
    let createdAt: Date
    let altitude: Double
    let latitude: Double
    let longitude: Double
    let timestamp: Date
    let heartRate: Double?
    var lap: Int?
    
    let accuracy: Double
    let altitudeAccuracy: Double
    let heading: Double
    let speed: Double
    let trueHeading: Double
    let headingAccuracy: Double
    let accelerationX: Double
    let accelerationY: Double
    let accelerationZ: Double
    let horizontalAccuracy: Double
    let verticalAccuracy: Double

    enum CodingKeys: String, CodingKey {
        case id
        case rideId = "ride_id"
        case createdAt = "created_at"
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
        case heartRate = "heart_rate"
        case lap
    }
    
    // Custom decoder to handle timestamps that come as either strings or doubles
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Handle id - could be string or UUID
        if let idString = try? container.decode(String.self, forKey: .id) {
            id = UUID(uuidString: idString) ?? UUID()
        } else {
            id = try container.decode(UUID.self, forKey: .id)
        }
        
        // Handle rideId - could be string or UUID
        if let rideIdString = try? container.decode(String.self, forKey: .rideId) {
            rideId = UUID(uuidString: rideIdString) ?? UUID()
        } else {
            rideId = try container.decode(UUID.self, forKey: .rideId)
        }
        
        latitude = try container.decode(Double.self, forKey: .latitude)
        longitude = try container.decode(Double.self, forKey: .longitude)
        altitude = try container.decodeIfPresent(Double.self, forKey: .altitude) ?? -1
        accuracy = try container.decodeIfPresent(Double.self, forKey: .accuracy) ?? -1
        altitudeAccuracy = try container.decodeIfPresent(Double.self, forKey: .altitudeAccuracy) ?? -1
        heading = try container.decodeIfPresent(Double.self, forKey: .heading) ?? -1
        speed = try container.decodeIfPresent(Double.self, forKey: .speed) ?? -1
        trueHeading = try container.decodeIfPresent(Double.self, forKey: .trueHeading) ?? -1
        headingAccuracy = try container.decodeIfPresent(Double.self, forKey: .headingAccuracy) ?? -1
        accelerationX = try container.decodeIfPresent(Double.self, forKey: .accelerationX) ?? -1
        accelerationY = try container.decodeIfPresent(Double.self, forKey: .accelerationY) ?? -1
        accelerationZ = try container.decodeIfPresent(Double.self, forKey: .accelerationZ) ?? -1
        horizontalAccuracy = try container.decodeIfPresent(Double.self, forKey: .horizontalAccuracy) ?? -1
        verticalAccuracy = try container.decodeIfPresent(Double.self, forKey: .verticalAccuracy) ?? -1
        heartRate = try container.decodeIfPresent(Double.self, forKey: .heartRate)
        lap = try container.decodeIfPresent(Int.self, forKey: .lap)
        
        // Handle timestamp - could be string or double
        let timestampValue: Double
        if let timestampString = try? container.decode(String.self, forKey: .timestamp) {
            // Try to parse as ISO8601 date first
            let formatter = ISO8601DateFormatter()
            if let date = formatter.date(from: timestampString) {
                timestampValue = date.timeIntervalSince1970
            } else if let timestampDouble = Double(timestampString) {
                // If not ISO8601, try parsing as string representation of double
                timestampValue = timestampDouble
            } else {
                // Fallback to current time if parsing fails
                timestampValue = Date().timeIntervalSince1970
            }
        } else if let timestampDouble = try? container.decode(Double.self, forKey: .timestamp) {
            timestampValue = timestampDouble
        } else {
            // Fallback to current time if neither format works
            timestampValue = Date().timeIntervalSince1970
        }
        
        timestamp = Date(timeIntervalSince1970: timestampValue)
        
        // Handle createdAt - use timestamp if not provided
        if let createdAtString = try? container.decode(String.self, forKey: .createdAt) {
            let formatter = ISO8601DateFormatter()
            createdAt = formatter.date(from: createdAtString) ?? timestamp
        } else if let createdAtDouble = try? container.decode(Double.self, forKey: .createdAt) {
            createdAt = Date(timeIntervalSince1970: createdAtDouble)
        } else {
            createdAt = timestamp
        }
    }

    init(id: UUID = UUID(),
         rideId: UUID,
         createdAt: Date = Date(),
         timestamp: Date = Date(),
         latitude: Double,
         longitude: Double,
         altitude: Double = -1,
         accuracy: Double = -1,
         altitudeAccuracy: Double = -1,
         heading: Double = -1,
         speed: Double = -1,
         trueHeading: Double = -1,
         headingAccuracy: Double = -1,
         accelerationX: Double = -1,
         accelerationY: Double = -1,
         accelerationZ: Double = -1,
         horizontalAccuracy: Double = -1,
         verticalAccuracy: Double = -1,
         heartRate: Double? = nil,
         lap: Int? = nil) {
        self.id = id
        self.rideId = rideId
        self.createdAt = createdAt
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
        self.heartRate = heartRate
        self.lap = lap
    }

    init(rideId: UUID, location: CLLocation, heading: CLHeading? = nil, acceleration: CMAcceleration? = nil) {
        self.init(
            rideId: rideId,
            timestamp: location.timestamp,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            altitude: location.altitude,
            accuracy: location.horizontalAccuracy,
            altitudeAccuracy: location.verticalAccuracy,
            heading: location.course >= 0 ? location.course : -1,
            speed: location.speed >= 0 ? location.speed : -1,
            trueHeading: heading?.trueHeading ?? -1,
            headingAccuracy: heading?.headingAccuracy ?? -1,
            accelerationX: acceleration?.x ?? -1,
            accelerationY: acceleration?.y ?? -1,
            accelerationZ: acceleration?.z ?? -1,
            horizontalAccuracy: location.horizontalAccuracy,
            verticalAccuracy: location.verticalAccuracy,
            heartRate: nil,
            lap: nil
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
            altitude: altitude,
            horizontalAccuracy: accuracy,
            verticalAccuracy: altitudeAccuracy,
            course: heading >= 0 ? heading : -1,
            speed: speed >= 0 ? speed : -1,
            timestamp: timestamp
        )
    }

    var date: Date {
        timestamp
    }

    var formattedSpeed: String {
        guard speed >= 0 else { return "-- km/h" }
        let kmh = speed * 3.6
        return String(format: "%.1f km/h", kmh)
    }

    var formattedAltitude: String {
        guard altitude != -1 else { return "-- m" }
        return String(format: "%.0f m", altitude)
    }

    static let sample = RideData(
        rideId: UUID(),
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
    let heartRate: Double?

    init(location: CLLocation) {
        self.latitude = location.coordinate.latitude
        self.longitude = location.coordinate.longitude
        self.altitude = location.altitude
        self.accuracy = location.horizontalAccuracy
        self.altitudeAccuracy = location.verticalAccuracy
        self.heading = location.course >= 0 ? location.course : nil
        self.speed = location.speed >= 0 ? location.speed : nil
        self.heartRate = nil
    }
}
