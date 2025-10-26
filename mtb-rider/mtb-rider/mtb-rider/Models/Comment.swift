//
//  Comment.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 26/10/2025.
//

struct Comment :Codable, Identifiable, Equatable {
    let id: String
    let userId :String
    let rideId :String
    let comment :String
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case rideId = "ride_id"
        case comment
    }
}
