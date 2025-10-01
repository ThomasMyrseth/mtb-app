import Foundation

struct Ride: Codable, Identifiable, Equatable {
    let id: String
    let startTime: Date
    var endTime: Date?
    var title: String
    var description: String?
    var totalDistance: Double
    var totalDuration: TimeInterval
    var status: RideStatus
    var synced: Bool
    var images: [String]
    var isPublic: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case startTime = "start_time"
        case endTime = "end_time"
        case title
        case description
        case totalDistance = "total_distance"
        case totalDuration = "total_duration"
        case status
        case synced
        case images
        case isPublic = "is_public"
    }

    init(id: String = UUID().uuidString,
         startTime: Date = Date(),
         endTime: Date? = nil,
         title: String = "My Ride",
         description: String? = nil,
         totalDistance: Double = 0,
         totalDuration: TimeInterval = 0,
         status: RideStatus = .active,
         synced: Bool = false,
         images: [String] = [],
         isPublic: Bool = false) {
        self.id = id
        self.startTime = startTime
        self.endTime = endTime
        self.title = title
        self.description = description
        self.totalDistance = totalDistance
        self.totalDuration = totalDuration
        self.status = status
        self.synced = synced
        self.images = images
        self.isPublic = isPublic
    }
}

enum RideStatus: String, Codable, CaseIterable {
    case active = "active"
    case completed = "completed"
    case paused = "paused"
}

extension Ride {
    var formattedDistance: String {
        let formatter = MeasurementFormatter()
        formatter.unitOptions = .providedUnit
        formatter.numberFormatter.maximumFractionDigits = 2

        let distance = Measurement(value: totalDistance / 1000, unit: UnitLength.kilometers)
        return formatter.string(from: distance)
    }

    var formattedDuration: String {
        let hours = Int(totalDuration) / 3600
        let minutes = Int(totalDuration) % 3600 / 60
        let seconds = Int(totalDuration) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }

    var averageSpeed: Double {
        guard totalDuration > 0 else { return 0 }
        return totalDistance / totalDuration * 3.6 // Convert m/s to km/h
    }

    var formattedAverageSpeed: String {
        String(format: "%.1f km/h", averageSpeed)
    }

    static let sample = Ride(
        title: "Morning Trail Ride",
        description: "Beautiful ride through the forest trails",
        totalDistance: 15420,
        totalDuration: 3600,
        status: .completed,
        isPublic: true
    )
}