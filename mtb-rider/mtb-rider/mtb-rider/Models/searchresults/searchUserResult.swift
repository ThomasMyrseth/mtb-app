//
//  searchUserResult.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 04/01/2026.
//

import Foundation

struct UserSearchResult: Identifiable, Codable, Equatable {
    let id: UUID
    let firstname: String
    let lastname: String

    var fullName: String {
        "\(firstname) \(lastname)"
    }
}
