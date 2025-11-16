//
//  CacheService.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 16/11/2025.
//
import Foundation
import Combine

class Cache: ObservableObject {
    static let shared = Cache()
    
    //userInfo
    @Published var currentUser: User?
    @Published var allMyPosts: [Post]? //includes all rides that are also set to private
    
    //feed info
    @Published var myLatestPost: Post?
    @Published var feedPosts: [Post]?
    
    //leaderboard info
    @Published var leaderboards :[Leaderboard]? // Changed to array to store multiple leaderboards
    @Published var nearbyTrailsIHaveRidden :[LeaderboardTrail]?
    @Published var allTrailNames :[LeaderboardTrail]?
    @Published var trailLeaderBoardInfo :[LeaderboardTrailInfo]? //be able to store multiple views

    //heatmap
    @Published var nearbyRidesResponse :NearbyRidesAPIResponse? // Changed to store full response with location data
    
    //trails
    @Published var nearbyTrails :NearbyTrailsResponse?
    private init() {}
}
