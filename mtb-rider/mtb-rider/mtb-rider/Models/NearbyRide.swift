//
//  NearbyRide.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 09/10/2025.
//

//used in API-service fetchNearbyRides()
// NearbyRidesResponse is just a Post
struct NearbyRidesResponse: Codable {
    let ride :Ride
    let rideData :[RideData]
    
    enum CodingKeys: String, CodingKey {
        case ride
        case rideData = "ride_data"
    }
}

// Wrapper for the API response
struct NearbyRidesAPIResponse: Codable {
    let success: Bool
    let rides: [NearbyRidesResponse]
    let searchCenter: SearchCenter
    let searchRadiusMeters: Double

    struct SearchCenter: Codable {
        let lng: Double
        let lat: Double
    }

    enum CodingKeys: String, CodingKey {
        case success
        case rides
        case searchCenter = "search_center"
        case searchRadiusMeters = "search_radius_meters"
    }
}
