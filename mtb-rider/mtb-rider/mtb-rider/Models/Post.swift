import Foundation

struct Post: Codable, Identifiable {
    var id: String { ride.id }
    let ride: Ride
    let rideData: [SimplifiedRidePoint]
    let trails: [Trail]
    let totalLikes: Int
    let user: User
    var comments: [Comment]

    enum CodingKeys: String, CodingKey {
        case ride
        case rideData = "ride_data"
        case trails
        case totalLikes = "total_likes"
        case user
        case comments
    }

    // Custom decoder to handle optional trails
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        ride = try container.decode(Ride.self, forKey: .ride)
        rideData = try container.decodeIfPresent([SimplifiedRidePoint].self, forKey: .rideData) ?? []
        trails = try container.decodeIfPresent([Trail].self, forKey: .trails) ?? []
        totalLikes = try container.decode(Int.self, forKey: .totalLikes)
        user = try container.decode(User.self, forKey: .user)
        comments = try container.decodeIfPresent([Comment].self, forKey: .comments) ?? []
    }

    init(id: String = UUID().uuidString,
         ride: Ride,
         rideData: [SimplifiedRidePoint] = [],
         trails: [Trail] = [],
         totalLikes: Int = 0,
         user: User,
         comments: [Comment] = []) {
        self.ride = ride
        self.rideData = rideData
        self.trails = trails
        self.totalLikes = totalLikes
        self.user = user
        self.comments = comments
    }
}

extension Post {
    var hasImages: Bool {
        !ride.images.isEmpty
    }

    var trailNames: String {
        if trails.isEmpty {
            return "Unknown Trail"
        }
        return trails.map { $0.name }.joined(separator: ", ")
    }

    var formattedLikes: String {
        if totalLikes == 0 {
            return "No likes"
        } else if totalLikes == 1 {
            return "1 like"
        } else {
            return "\(totalLikes) likes"
        }
    }

    static let sample = Post(
        ride: Ride.sample,
        rideData: [],
        trails: [Trail.sample],
        totalLikes: 24,
        user: User.sample
    )
}
