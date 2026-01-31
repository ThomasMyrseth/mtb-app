//
//  CacheService.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 16/11/2025.
//
import Foundation
import Combine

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

actor Cache: ObservableObject {
    static let shared = Cache()
    
    //userInfo
    private var currentUser: User?
    private var allMyPosts: [Post]? //includes all rides that are also set to private

    //feed info
    private var globalMyLatestPost: Post?
    private var globalFeedPosts: [Post]?
    private var friendsMyLatestPost: Post?
    private var friendsFeedPosts: [Post]?
    
    //leaderboard info
    private var leaderboards :[Leaderboard]? // Changed to array to store multiple leaderboards
    private var nearbyTrailsIHaveRidden :[LeaderboardTrail]?
    private var allTrailNames :[LeaderboardTrail]?
    private var nearbyTrailNames: [LeaderboardTrail]?
    private var trailLeaderBoardInfo :[LeaderboardTrailInfo]? //be able to store multiple views

    //heatmap
    private var nearbyRidesResponse :NearbyRidesAPIResponse? // Changed to store full response with location data
    private var heatMapTrails :[Trail]?
    private var heatMapRides :[GroupedRideSegment]?
    
    //trails
    private var nearbyTrails :NearbyTrailsResponse?
    private init() {}
}

// MARK: - User Cache
extension Cache {
    func getCurrentUser() -> User? {
        currentUser
    }

    func setCurrentUser(_ user: User?) {
        currentUser = user
    }
}

// MARK: - Posts Cache
extension Cache {
    func getAllMyPosts() -> [Post]? {
        allMyPosts
    }

    func setAllMyPosts(_ posts: [Post]?) {
        allMyPosts = posts
    }
}

// MARK: - Feed Cache
extension Cache {
    func getFeed(type: FeedType) -> (Post, [Post])? {
        switch type {
        case .global:
            guard let myLatestPost = globalMyLatestPost,
                  let feedPosts = globalFeedPosts else { return nil }
            return (myLatestPost, feedPosts)
        case .friends:
            guard let myLatestPost = friendsMyLatestPost,
                  let feedPosts = friendsFeedPosts else { return nil }
            return (myLatestPost, feedPosts)
        }
    }

    func setFeed(type: FeedType, myLatestPost: Post, posts: [Post]) {
        switch type {
        case .global:
            self.globalMyLatestPost = myLatestPost
            self.globalFeedPosts = posts
        case .friends:
            self.friendsMyLatestPost = myLatestPost
            self.friendsFeedPosts = posts
        }
    }
}

// MARK: - Leaderboard Cache
extension Cache {
    func getLeaderboards() -> [Leaderboard]? {
        leaderboards
    }

    func setLeaderboards(_ leaderboards: [Leaderboard]?) {
        self.leaderboards = leaderboards
    }

    func getLeaderboard(forTrailId trailId: String) -> Leaderboard? {
        leaderboards?.first(where: { $0.trail.id.uuidString == trailId })
    }

    func addOrUpdateLeaderboard(_ leaderboard: Leaderboard) {
        if leaderboards == nil {
            leaderboards = [leaderboard]
        } else {
            leaderboards?.removeAll(where: { $0.trail.id.uuidString == leaderboard.trail.id.uuidString })
            leaderboards?.append(leaderboard)
        }
    }
}

// MARK: - Trail Cache
extension Cache {
    func getNearbyTrailsIHaveRidden() -> [LeaderboardTrail]? {
        nearbyTrailsIHaveRidden
    }

    func setNearbyTrailsIHaveRidden(_ trails: [LeaderboardTrail]?) {
        nearbyTrailsIHaveRidden = trails
    }

    func getAllTrailNames() -> [LeaderboardTrail]? {
        allTrailNames
    }
    
    func getNearbyTrailNames() -> [LeaderboardTrail]? {
        nearbyTrailNames
    }


    func setAllTrailNames(_ trails: [LeaderboardTrail]?) {
        allTrailNames = trails
    }

    func setNearbyTrailNames(_ trails: [LeaderboardTrail]?) {
        nearbyTrailNames = trails
    }
    
    func getTrailLeaderboardInfo(forTrailId trailId: String) -> LeaderboardTrailInfo? {
        trailLeaderBoardInfo?.first(where: { $0.trail.id.uuidString == trailId })
    }

    func addOrUpdateTrailLeaderboardInfo(_ info: LeaderboardTrailInfo) {
        if trailLeaderBoardInfo == nil {
            trailLeaderBoardInfo = [info]
        } else {
            trailLeaderBoardInfo?.removeAll(where: { $0.trail.id.uuidString == info.trail.id.uuidString })
            trailLeaderBoardInfo?.append(info)
        }
    }
}


// MARK: - Nearby Rides Cache
extension Cache {
    func getNearbyRides(latitude: Double, longitude: Double, radius: Double) -> [NearbyRidesResponse]? {
        guard let cachedResponse = nearbyRidesResponse else { return nil }

        let isSameLocation = abs(cachedResponse.searchCenter.lat - latitude) < 0.001 &&
                             abs(cachedResponse.searchCenter.lng - longitude) < 0.001
        let isSameRadius = abs(cachedResponse.searchRadiusMeters - radius) < 1.0

        if isSameLocation && isSameRadius {
            return cachedResponse.rides
        }
        return nil
    }

    func setNearbyRides(_ response: NearbyRidesAPIResponse) {
        nearbyRidesResponse = response
    }
}

// MARK: - Nearby Trails Cache
extension Cache {
    func getNearbyTrails(latitude: Double, longitude: Double, radius: Double) -> NearbyTrailsResponse? {
        guard let cachedResponse = nearbyTrails else { return nil }

        let isSameLocation = abs(cachedResponse.searchCenter.lat - latitude) < 0.001 &&
                             abs(cachedResponse.searchCenter.lng - longitude) < 0.001
        let isSameRadius = abs(cachedResponse.searchRadiusMeters - radius) < 1.0

        if isSameLocation && isSameRadius {
            return cachedResponse
        }
        return nil
    }

    func setNearbyTrails(_ response: NearbyTrailsResponse) {
        nearbyTrails = response
    }
}

// MARK: - Cache Clearing
extension Cache {
    /// Clears all cached data
    func clearAll() {
        currentUser = nil
        allMyPosts = nil
        globalMyLatestPost = nil
        globalFeedPosts = nil
        friendsMyLatestPost = nil
        friendsFeedPosts = nil
        leaderboards = nil
        nearbyTrailsIHaveRidden = nil
        allTrailNames = nil
        trailLeaderBoardInfo = nil
        nearbyRidesResponse = nil
        nearbyTrails = nil
    }

    /// Clears only user-related cache
    func clearUserCache() {
        currentUser = nil
    }

    /// Clears only feed-related cache
    func clearFeedCache() {
        globalMyLatestPost = nil
        globalFeedPosts = nil
        friendsMyLatestPost = nil
        friendsFeedPosts = nil
        allMyPosts = nil
    }

    /// Clears only leaderboard-related cache
    func clearLeaderboardCache() {
        leaderboards = nil
        trailLeaderBoardInfo = nil
    }

    /// Clears only trail-related cache
    func clearTrailCache() {
        nearbyTrailsIHaveRidden = nil
        allTrailNames = nil
        nearbyTrails = nil
    }

    /// Clears only location-based cache (rides and trails)
    func clearLocationCache() {
        nearbyRidesResponse = nil
        nearbyTrails = nil
    }
}
