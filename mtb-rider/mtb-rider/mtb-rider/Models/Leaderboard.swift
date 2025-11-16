//
//  Leaderboard.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 13/11/2025.
//

import Foundation

struct Leaderboard: Codable, Equatable {
    let trail: Trail
    let myEntry: Post? // Optional - nil if user hasn't ridden this trail
    let myPosition: Int? // Optional - nil if user hasn't ridden this trail
    let topEntries: [Post] // Array of top entries, ordered by duration

    enum CodingKeys: String, CodingKey {
        case trail
        case myEntry = "my_entry"
        case myPosition = "my_position"
        case topEntries = "top_entries"
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.trail = try values.decode(Trail.self, forKey: .trail)
        self.myEntry = try values.decodeIfPresent(Post.self, forKey: .myEntry)
        self.topEntries = try values.decode([Post].self, forKey: .topEntries)
        self.myPosition = try values.decodeIfPresent(Int.self, forKey: .myPosition)
    }
}


struct LeaderboardTrail: Codable, Equatable, Identifiable, Hashable {
    let id: String
    let name: String
    let hasRidden: Bool
    let myPosition: Int?
    let bestTimeMs: Int?
    let myTimeMs: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case hasRidden = "has_ridden"
        case myPosition = "my_position"
        case bestTimeMs = "best_time_ms"
        case myTimeMs = "my_time_ms"
    }
}

struct LeaderboardTrailInfo: Codable, Equatable {
    let trail :Trail
    let rides: [Post]
    let myRide: Post?
    let myPosition: Int?
    let bestTimeMs: Int?
    let bestTimeRideId: String?
    let myTimeMs: Int?

    enum CodingKeys: String, CodingKey {
        case trail
        case rides
        case myRide = "my_ride"
        case myPosition = "my_position"
        case bestTimeMs = "best_time_ms"
        case bestTimeRideId = "best_time_ride_id"
        case myTimeMs = "my_time_ms"
    }

}
