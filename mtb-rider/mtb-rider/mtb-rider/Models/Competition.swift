import Foundation

struct Competition: Codable, Identifiable {
    let id: UUID
    let createdAt: Date
    let segmentId: UUID
    let createdBy: UUID
    let name: String
    let description: String?
    let startsAt: Date
    let endsAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case segmentId = "segment_id"
        case createdBy = "created_by"
        case name
        case description
        case startsAt = "starts_at"
        case endsAt = "ends_at"
    }

    var isActive: Bool {
        let now = Date()
        return now >= startsAt && now <= endsAt
    }

    var isExpired: Bool { Date() > endsAt }
}

struct CompetitionEntry: Codable, Identifiable {
    let id: UUID
    let createdAt: Date?
    let competitionId: UUID
    let userId: UUID
    let startTime: Date
    let endTime: Date
    let rideId: UUID?
    let segmentRideId: UUID?

    var durationMs: Int {
        Int(endTime.timeIntervalSince(startTime) * 1000)
    }

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case competitionId = "competition_id"
        case userId = "user_id"
        case startTime = "start_time"
        case endTime = "end_time"
        case rideId = "ride_id"
        case segmentRideId = "segment_ride_id"
    }
}

struct CompetitionLeaderboardEntry: Codable, Identifiable {
    let id: UUID
    let competitionId: UUID
    let userId: UUID
    let startTime: Date
    let endTime: Date
    let durationMs: Int
    let globalRank: Int
    let firstname: String?
    let lastname: String?
    let profileImageUrl: String?

    var displayName: String {
        [firstname, lastname].compactMap { $0 }.joined(separator: " ")
    }

    enum CodingKeys: String, CodingKey {
        case id
        case competitionId = "competition_id"
        case userId = "user_id"
        case startTime = "start_time"
        case endTime = "end_time"
        case durationMs = "duration_ms"
        case globalRank = "global_rank"
        case firstname
        case lastname
        case profileImageUrl = "profile_image_url"
    }
}

struct CompetitionWithEntries: Codable, Identifiable {
    let id: UUID
    let createdAt: Date
    let segmentId: UUID
    let createdBy: UUID
    let name: String
    let description: String?
    let startsAt: Date
    let endsAt: Date
    let entries: [CompetitionLeaderboardEntry]
    let myEntry: CompetitionLeaderboardEntry?
    let myPosition: Int?
    let bestTimeMs: Int?

    var isActive: Bool {
        let now = Date()
        return now >= startsAt && now <= endsAt
    }

    var isExpired: Bool { Date() > endsAt }

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case segmentId = "segment_id"
        case createdBy = "created_by"
        case name
        case description
        case startsAt = "starts_at"
        case endsAt = "ends_at"
        case entries
        case myEntry = "my_entry"
        case myPosition = "my_position"
        case bestTimeMs = "best_time_ms"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        segmentId = try c.decode(UUID.self, forKey: .segmentId)
        createdBy = try c.decode(UUID.self, forKey: .createdBy)
        name = try c.decode(String.self, forKey: .name)
        description = try? c.decode(String.self, forKey: .description)
        startsAt = try c.decode(Date.self, forKey: .startsAt)
        endsAt = try c.decode(Date.self, forKey: .endsAt)
        entries = (try? c.decode([CompetitionLeaderboardEntry].self, forKey: .entries)) ?? []
        myEntry = try? c.decode(CompetitionLeaderboardEntry.self, forKey: .myEntry)
        myPosition = try? c.decode(Int.self, forKey: .myPosition)
        bestTimeMs = try? c.decode(Int.self, forKey: .bestTimeMs)
    }
}

struct MyCompetitions: Codable {
    let created: [Competition]
    let entered: [Competition]
}
