//
//  CacheService.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 16/11/2025.
//
import Foundation

enum CachePolicy {
    case cached
    case force
}

enum FeedType: String, CaseIterable {
    case global = "Global"
    case friends = "Friends"

    var endpoint: String {
        switch self {
        case .global: return "/feed/my-feed"
        case .friends: return "/feed/friends-feed"
        }
    }
}
