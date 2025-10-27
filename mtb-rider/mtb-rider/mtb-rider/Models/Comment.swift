//
//  Comment.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 26/10/2025.
//

import Foundation

struct Comment :Codable, Identifiable, Equatable {
    let id: UUID
    let createdAt: Date
    let userId :UUID
    let rideId :UUID
    let comment :String
    let userName :String
    
    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case userId = "user_id"
        case rideId = "ride_id"
        case comment
        case userName = "user_name"
    }
    
    
}
