//
//  NearbyRide.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 09/10/2025.
//

//used in API-service fetchNearbyRides()
struct NearbyRidesResponse: Codable {
    let ride: Ride
    let trailsAtRide: [RideAtTrail]
    let rideData : [RideData]

    enum CodingKeys: String, CodingKey {
        case trailsAtRide = "trails_at_ride"
        case ride
        case rideData = "ride_data"
    }
}
