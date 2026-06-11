import Foundation

struct Post: Codable, Identifiable {
    var id: String { ride.id }
    let ride: Ride
    let rideData: [SimplifiedRidePoint]
    let trails: [Trail]
    let segments: [SegmentWithRides]
    let likes: [Like]
    let user: User
    var comments: [Comment]

    enum CodingKeys: String, CodingKey {
        case ride
        case rideData = "ride_data"
        case trails
        case segments
        case likes
        case user
        case comments
    }

    // Custom decoder to handle optional trails
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        ride = try container.decode(Ride.self, forKey: .ride)
        rideData = try container.decodeIfPresent([SimplifiedRidePoint].self, forKey: .rideData) ?? []
        trails = try container.decodeIfPresent([Trail].self, forKey: .trails) ?? []
        segments = (try? container.decodeIfPresent([SegmentWithRides].self, forKey: .segments)) ?? []
        likes = try container.decodeIfPresent([Like].self, forKey: .likes) ?? []
        user = try container.decode(User.self, forKey: .user)
        comments = try container.decodeIfPresent([Comment].self, forKey: .comments) ?? []
    }

    init(id: String = UUID().uuidString,
         ride: Ride,
         rideData: [SimplifiedRidePoint] = [],
         trails: [Trail] = [],
         segments: [SegmentWithRides] = [],
         likes: [Like] = [],
         user: User,
         comments: [Comment] = []) {
        self.ride = ride
        self.rideData = rideData
        self.trails = trails
        self.segments = segments
        self.likes = likes
        self.user = user
        self.comments = comments
    }
}

extension Post {
    var hasImages: Bool {
        !ride.images.isEmpty
    }

    var totalLikes: Int {
        likes.count
    }

    func isLikedBy(userId: String) -> Bool {
        likes.contains { $0.likedBy.uuidString.lowercased() == userId.lowercased() }
    }

    var trailNames: String {
        if trails.isEmpty {
            return "Unknown Trail"
        }
        return trails.map { $0.name }.joined(separator: ", ")
    }
    static let sample = Post(
        ride: Ride.sample,
        rideData: [],
        trails: [Trail.sample],
        likes: [],
        user: User.sample
    )
}
