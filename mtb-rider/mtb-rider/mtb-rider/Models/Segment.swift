import Foundation

struct SegmentRide: Codable, Identifiable {
    let id: UUID
    let segmentId: UUID
    let createdAt: Date?
    let userId: UUID
    let rideId: UUID
    let startTime: Date
    let endTime: Date

    var durationMs: Int {
        Int(endTime.timeIntervalSince(startTime) * 1000)
    }

    enum CodingKeys: String, CodingKey {
        case id
        case segmentId = "segment_id"
        case createdAt = "created_at"
        case userId = "user_id"
        case rideId = "ride_id"
        case startTime = "start_time"
        case endTime = "end_time"
    }
}

struct SegmentWithRides: Codable, Identifiable {
    let id: UUID
    let createdAt: Date?
    let name: String
    let coordinates: [[Double]]?
    let createdBy: UUID?
    let rideCount: Int
    let riddenBy: [UUID]
    let trailId: UUID?
    let rides: [SegmentRide]

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case name
        case coordinates
        case createdBy = "created_by"
        case rideCount = "ride_count"
        case riddenBy = "ridden_by"
        case trailId = "trail_id"
        case rides
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        createdAt = try? c.decode(Date.self, forKey: .createdAt)
        name = try c.decode(String.self, forKey: .name)
        coordinates = try? c.decode([[Double]].self, forKey: .coordinates)
        createdBy = try? c.decode(UUID.self, forKey: .createdBy)
        rideCount = (try? c.decode(Int.self, forKey: .rideCount)) ?? 0
        riddenBy = (try? c.decode([UUID].self, forKey: .riddenBy)) ?? []
        trailId = try? c.decode(UUID.self, forKey: .trailId)
        rides = (try? c.decode([SegmentRide].self, forKey: .rides)) ?? []
    }
}

extension SegmentWithRides {
    func userRank(for rideId: String) -> Int? {
        guard let myRide = rides.first(where: { $0.rideId.uuidString == rideId }) else { return nil }
        let sorted = rides.sorted { $0.durationMs < $1.durationMs }
        guard let idx = sorted.firstIndex(where: { $0.id == myRide.id }) else { return nil }
        return idx + 1
    }

    static func formatDuration(ms: Int) -> String {
        let totalSeconds = ms / 1000
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        let centis = (ms % 1000) / 10
        return minutes > 0
            ? String(format: "%d:%02d.%02d", minutes, seconds, centis)
            : String(format: "%d.%02d s", seconds, centis)
    }
}
