import Foundation
import CoreLocation

struct Trail: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    let description: String
    let difficulty: String
    let style: String
    let coordinates: [[Double]]

    init(id: String = UUID().uuidString,
         name: String,
         description: String,
         difficulty: String,
         style: String,
         coordinates: [[Double]] = []) {
        self.id = id
        self.name = name
        self.description = description
        self.difficulty = difficulty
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
        name: "Mountain Loop Trail",
        description: "A challenging trail with stunning mountain views",
        difficulty: "intermediate",
        style: "cross_country",
        coordinates: [[-122.4194, 37.7749], [-122.4094, 37.7849]]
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