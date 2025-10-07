import Foundation
import CoreLocation

struct Trail: Codable, Identifiable, Equatable {
    let id: UUID
    let createdAt :Date
    let createdBy :UUID
    let description: String
    let difficulty: String
    let distanceFromStart: Double
    let name :String
    let style: String
    let coordinates: [[Double]]

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case createdBy = "created_by"
        case description
        case difficulty
        case distanceFromStart = "distance_from_start"
        case name
        case style
        case coordinates
    }

    // Custom decoder to handle coordinates that come as either string or array
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // ID
        let idString = try container.decode(String.self, forKey: .id)
        guard let uuid = UUID(uuidString: idString) else {
            throw DecodingError.dataCorruptedError(forKey: .id,
                                                   in: container,
                                                   debugDescription: "Invalid UUID string.")
        }
        self.id = uuid
        
        // createdAt
        let createdAtString = try container.decode(String.self, forKey: .createdAt)
        guard let createdAtDate = ISO8601DateFormatter().date(from: createdAtString) else {
            throw DecodingError.dataCorruptedError(forKey: .createdAt,
                                                   in: container,
                                                   debugDescription: "Invalid ISO8601 date string.")
        }
        self.createdAt = createdAtDate
        
        // createdBy
        let createdByString = try container.decode(String.self, forKey: .createdBy)
        guard let createdByUUID = UUID(uuidString: createdByString) else {
            throw DecodingError.dataCorruptedError(forKey: .createdBy,
                                                   in: container,
                                                   debugDescription: "Invalid UUID string for createdBy")
        }
        self.createdBy = createdByUUID
        
        // Remaining properties
        self.description = try container.decode(String.self, forKey: .description)
        self.difficulty = try container.decode(String.self, forKey: .difficulty)
        self.style = try container.decode(String.self, forKey: .style)
        self.distanceFromStart = try container.decode(Double.self, forKey: .distanceFromStart)
        self.name = try container.decode(String.self, forKey: .name)
        self.coordinates = try container.decode([[Double]].self, forKey: .coordinates)
    }

    // Regular initializer for creating trails
    init(id: UUID = UUID(),
         createdAt: Date = Date(),
         createdBy: UUID,
         description: String,
         difficulty: String,
         distanceFromStart: Double,
         name: String,
         style: String,
         coordinates: [[Double]]) {
        self.id = id
        self.createdAt = createdAt
        self.createdBy = createdBy
        self.description = description
        self.difficulty = difficulty
        self.distanceFromStart = distanceFromStart
        self.name = name
        self.style = style
        self.coordinates = coordinates
    }
}

extension Trail {
    var difficultyLevel: TrailDifficulty {
        TrailDifficulty(rawValue: difficulty.lowercased()) ?? .unknown
    }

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
        difficulty: "intermediate",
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

enum TrailDifficulty: String, CaseIterable {
    case beginner = "beginner"
    case intermediate = "intermediate"
    case advanced = "advanced"
    case expert = "expert"
    case unknown = "unknown"

    var displayName: String {
        switch self {
        case .beginner: return "Beginner"
        case .intermediate: return "Intermediate"
        case .advanced: return "Advanced"
        case .expert: return "Expert"
        case .unknown: return "Unknown"
        }
    }

    var color: String {
        switch self {
        case .beginner: return "green"
        case .intermediate: return "blue"
        case .advanced: return "red"
        case .expert: return "black"
        case .unknown: return "gray"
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
