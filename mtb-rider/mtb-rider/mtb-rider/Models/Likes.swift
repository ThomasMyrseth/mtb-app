//
//  Likes.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 27/05/2026.
//
import Foundation

struct Like: Codable {
    let id: UUID
    let createdAt: Date
    let likedBy: UUID
    let rideId: UUID

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case likedBy = "liked_by"
        case rideId = "ride_id"
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try values.decode(UUID.self, forKey: .id)
        self.createdAt = try values.decode(Date.self, forKey: .createdAt)
        self.likedBy = try values.decode(UUID.self, forKey: .likedBy)
        self.rideId = try values.decode(UUID.self, forKey: .rideId)
    }
}
