import Foundation
import CoreLocation
import MapKit

struct Trail: Codable, Identifiable {
    let id: UUID
    let createdAt: Date
    let createdBy: UUID
    let description: String
    let distanceFromStart: Double
    let name: String
    let style: String
    var coordinates: [[Double]]
    let riddenBy: [UUID]
    let ridesAtTrail: [RideAtTrail]?
    let rideCount: Int
    var averageRating: Double?
    var averageDifficulty: Double?
    var averageFlowiness: Double?
    var averageRoughness: Double?
    var averageSpeedyness: Double?
    var averageCrowdiness: Double?
    var hasJumps: Bool?
    var imageUrls: [String]?
    let mapRect: MKMapRect

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case createdBy = "created_by"
        case description
        case distanceFromStart = "distance_from_start"
        case name
        case style
        case coordinates
        case riddenBy = "ridden_by"
        case ridesAtTrail = "rides_at_trail"
        case rideCount = "ride_count"
        case averageRating = "average_rating"
        case averageDifficulty = "average_difficulty"
        case averageFlowiness = "average_flowiness"
        case averageRoughness = "average_roughness"
        case averageSpeedyness = "average_speedyness"
        case averageCrowdiness = "average_crowdiness"
        case hasJumps = "has_jumps"
        case imageUrls = "image_urls"
    }

    // Custom decoder to handle coordinates that come as either string or array
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // ID - handle both string and UUID formats
        if let idString = try? container.decode(String.self, forKey: .id) {
            guard let uuid = UUID(uuidString: idString) else {
                throw DecodingError.dataCorruptedError(forKey: .id,
                                                       in: container,
                                                       debugDescription: "Invalid UUID string: '\(idString)'")
            }
            self.id = uuid
        } else {
            self.id = try container.decode(UUID.self, forKey: .id)
        }
        
        // createdAt (optional in JSON)
        if let createdAtString = try container.decodeIfPresent(String.self, forKey: .createdAt) {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            self.createdAt = formatter.date(from: createdAtString)
                ?? ISO8601DateFormatter().date(from: createdAtString)
                ?? Date() // fallback to now
        } else {
            self.createdAt = Date()
        }
        
        // createdBy (optional in JSON) - handle both string and UUID formats
        if let createdByString = try container.decodeIfPresent(String.self, forKey: .createdBy) {
            if let createdByUUID = UUID(uuidString: createdByString) {
                self.createdBy = createdByUUID
            } else {
                // If string is not a valid UUID, use a default UUID
                self.createdBy = UUID()
            }
        } else if let createdByUUID = try container.decodeIfPresent(UUID.self, forKey: .createdBy) {
            self.createdBy = createdByUUID
        } else {
            self.createdBy = UUID()
        }
        
        // Remaining properties
        self.description = try container.decode(String.self, forKey: .description)
        self.style = try container.decodeIfPresent(String.self, forKey: .style) ?? "unknown"
        self.distanceFromStart = try container.decodeIfPresent(Double.self, forKey: .distanceFromStart) ?? 0.0
        self.name = try container.decode(String.self, forKey: .name)
        self.riddenBy = try container.decodeIfPresent([UUID].self, forKey: .riddenBy) ?? []
        self.ridesAtTrail = try container.decodeIfPresent([RideAtTrail].self, forKey: .ridesAtTrail)
        self.rideCount = try container.decodeIfPresent(Int.self, forKey: .rideCount) ?? 0
        self.averageRating = try container.decodeIfPresent(Double.self, forKey: .averageRating)
        self.averageDifficulty = try container.decodeIfPresent(Double.self, forKey: .averageDifficulty)
        self.averageFlowiness = try container.decodeIfPresent(Double.self, forKey: .averageFlowiness)
        self.averageRoughness = try container.decodeIfPresent(Double.self, forKey: .averageRoughness)
        self.averageSpeedyness = try container.decodeIfPresent(Double.self, forKey: .averageSpeedyness)
        self.averageCrowdiness = try container.decodeIfPresent(Double.self, forKey: .averageCrowdiness)
        self.hasJumps = try container.decodeIfPresent(Bool.self, forKey: .hasJumps)
        self.imageUrls = try container.decodeIfPresent([String].self, forKey: .imageUrls)
        // Handle coordinates that can be either string or array
        if let coordinatesString = try? container.decode(String.self, forKey: .coordinates) {
            // Try to parse JSON string into coordinate array
            if let data = coordinatesString.data(using: .utf8) {
                do {
                    self.coordinates = try JSONDecoder().decode([[Double]].self, from: data)
                } catch {
                    // If parsing fails, create empty coordinates
                    self.coordinates = []
                }
            } else {
                self.coordinates = []
            }
        } else {
            // Try to decode as array directly
            self.coordinates = try container.decodeIfPresent([[Double]].self, forKey: .coordinates) ?? []
        }
        
        self.mapRect = Self.computeMapRect(from: self.coordinates)
    }

    // Regular initializer for creating trails
    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        createdBy: UUID = UUID(),
        description: String,
        distanceFromStart: Double,
        name: String,
        style: String,
        coordinates: [[Double]],
        riddenBy: [UUID] = [],
        ridesAtTrail: [RideAtTrail]? = nil,
        rideCount: Int = 0,
        averageRating: Double? = nil,
        averageDifficulty: Double? = nil,
        averageFlowiness: Double? = nil,
        averageRoughness: Double? = nil,
        averageSpeedyness: Double? = nil,
        averageCrowdiness: Double? = nil,
        hasJumps: Bool? = nil,
        imageUrls: [String]? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.createdBy = createdBy
        self.description = description
        self.distanceFromStart = distanceFromStart
        self.name = name
        self.style = style
        self.coordinates = coordinates
        self.riddenBy = riddenBy
        self.ridesAtTrail = ridesAtTrail
        self.rideCount = rideCount
        self.averageRating = averageRating
        self.averageDifficulty = averageDifficulty
        self.averageFlowiness = averageFlowiness
        self.averageRoughness = averageRoughness
        self.averageSpeedyness = averageSpeedyness
        self.averageCrowdiness = averageCrowdiness
        self.hasJumps = hasJumps
        self.imageUrls = imageUrls
        self.mapRect = Self.computeMapRect(from: coordinates)
    }
    
    private static func computeMapRect(from coordinates: [[Double]]) -> MKMapRect {
        guard !coordinates.isEmpty else { return .null }

        var minLat = Double.greatestFiniteMagnitude
        var maxLat = -Double.greatestFiniteMagnitude
        var minLon = Double.greatestFiniteMagnitude
        var maxLon = -Double.greatestFiniteMagnitude

        for coord in coordinates where coord.count >= 2 {
            let lon = coord[0]
            let lat = coord[1]

            minLat = min(minLat, lat)
            maxLat = max(maxLat, lat)
            minLon = min(minLon, lon)
            maxLon = max(maxLon, lon)
        }

        let sw = MKMapPoint(CLLocationCoordinate2D(latitude: minLat, longitude: minLon))
        let ne = MKMapPoint(CLLocationCoordinate2D(latitude: maxLat, longitude: maxLon))

        return MKMapRect(
            x: min(sw.x, ne.x),
            y: min(sw.y, ne.y),
            width: abs(ne.x - sw.x),
            height: abs(ne.y - sw.y)
        )
    }
}

extension Trail {
    var displayValue: TrailDifficulty {
        guard let value = averageDifficulty else { return .unknown }

        switch value {
        case 0..<3:
            return .easy
        case 3..<5:
            return .intermediate
        case 5..<8:
            return .hard
        case 8...10:
            return .extreme
        default:
            return .unknown
        }
    }
}

extension Trail {
    var styleType: TrailStyle {
        TrailStyle(rawValue: style.lowercased()) ?? .unknown
    }

    var locationCoordinates: [CLLocationCoordinate2D] {
        coordinates.compactMap { coord in
            guard coord.count >= 2 else { return nil }
            return CLLocationCoordinate2D(latitude: coord[1], longitude: coord[0])
        }
    }

    static let sample = Trail(
        createdBy: UUID(),
        description: "A scenic mountain bike trail with moderate climbs and fast descents through forest terrain.",
        distanceFromStart: 0.0,
        name: "Pine Ridge Trail",
        style: "trail",
        coordinates: [
            [-122.4194, 37.7749], // longitude, latitude (SF area)
            [-122.4184, 37.7759],
            [-122.4174, 37.7769],
            [-122.4164, 37.7779],
            [-122.4154, 37.7789],
            [-122.4144, 37.7799]
        ]
    )
}


extension Trail {
    var centroidLocation: CLLocation? {
        guard !coordinates.isEmpty else { return nil }

        let (latSum, lonSum) = coordinates.reduce((0.0, 0.0)) {
            ($0.0 + $1[1], $0.1 + $1[0]) // [lon, lat]
        }

        let count = Double(coordinates.count)
        return CLLocation(latitude: latSum / count, longitude: lonSum / count)
    }
}



enum TrailDifficulty: String, CaseIterable {
    case easy = "🟢 Easy"
    case intermediate = "🟡 Intermediate"
    case hard = "🔴 Hard"
    case extreme = "⚫️ Extreme (You're warned)"
    case unknown = "❓Unknown"
    
    var color: String {
        switch self {
        case .easy: return "green"
        case .intermediate: return "blue"
        case .hard: return "red"
        case .extreme: return "black"
        case .unknown: return "gray"
        }
    }
    
    var displayName: String {
        switch self {
        case .easy: return "Easy"
        case .intermediate: return "Moderate"
        case .hard: return "Hard"
        case .extreme: return "Extreme"
        case .unknown: return "Unknown"
        }
    }
    
    var intValue: Int {
        switch self {
        case .easy: return 1
        case .intermediate: return 4
        case .hard: return 6
        case .extreme: return 9
        case .unknown: return 0
        }
    }
}

extension TrailDifficulty {
    static func from(_ rating: Int) -> TrailDifficulty {
        switch rating {
        case 0..<3:
            return .easy
        case 3..<5:
            return .intermediate
        case 5..<8:
            return .hard
        case 8..<11:
            return .extreme
        default:
            return .unknown
        }
    }
}


enum TrailStyle: String, CaseIterable {
    case crossCountry = "cross_country"
    case downhill = "downhill"
    case enduro = "enduro"
    case freeride = "freeride"
    case trail = "trail"
    case unknown = "unknown"

    var displayName: String {
        switch self {
        case .crossCountry: return "Cross Country"
        case .downhill: return "Downhill"
        case .enduro: return "Enduro"
        case .freeride: return "Freeride"
        case .trail: return "Trail"
        case .unknown: return "Unknown"
        }
    }
}


