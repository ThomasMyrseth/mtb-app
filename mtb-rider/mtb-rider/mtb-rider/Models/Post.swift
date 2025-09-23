import Foundation

struct Post: Codable, Identifiable, Equatable {
    var id: String { ride.id }
    let ride: Ride
    let rideData: [RideData]
    let trails: [Trail]
    let totalLikes: Int
    let user: User

    enum CodingKeys: String, CodingKey {
        case ride
        case rideData = "ride_data"
        case trails
        case totalLikes = "total_likes"
        case user
    }

    init(id: String = UUID().uuidString,
         ride: Ride,
         rideData: [RideData] = [],
         trails: [Trail] = [],
         totalLikes: Int = 0,
         user: User) {
        self.ride = ride
        self.rideData = rideData
        self.trails = trails
        self.totalLikes = totalLikes
        self.user = user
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
        rideData: [RideData.sample],
        trails: [Trail.sample],
        totalLikes: 24,
        user: User.sample
    )
}
