//
//  Leaderboard.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 13/11/2025.
//

import Foundation

struct Leaderboard: Codable, Identifiable, Equatable {
    let trail: Trail;
    let myEntry: Post;
    let myPosition: Int; //calculated on the server, passed to frontend
    let topEntries: [Post]; //stored in order based on duration
    
    enum CodingKeys: String, CodingKey {
        case trail
        case myEntry = "my_entry"
        case myPosition = "my_position"
        case topEntries = "top_entries"
    }
    
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.trail = try values.decode(Trail.self, forKey: .trail)
        self.myEntry = try values.decode(Post.self, forKey: .myEntry)
        self.topEntries = try values.decode([Post].self, forKey: .topEntries)
        self.myPosition = try values.decode(Int.self, forKey: .myPosition)
    }
}
