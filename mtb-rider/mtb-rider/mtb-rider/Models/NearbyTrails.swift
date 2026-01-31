//
//  NearbyTrails.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 09/10/2025.
//


//used in API-service fecthNearbyTrails()
struct NearbyTrailsResponse: Codable {
    let success: Bool
    let trails: [Trail]
    let ridesAtTrails: [RideAtTrail]
    let count: Int
    let searchCenter: SearchCenter
    let searchRadiusMeters: Double

    enum CodingKeys: String, CodingKey {
        case success
        case trails
        case ridesAtTrails = "rides_at_trails"
        case count
        case searchCenter = "search_center"
        case searchRadiusMeters = "search_radius_meters"
    }

    struct SearchCenter: Codable {
        let lng: Double
        let lat: Double
    }
}

/// Response for /trails/at-point endpoint
struct TrailAtPointResponse: Codable {
    let success: Bool
    let trail: Trail
}
