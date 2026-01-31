//
//  HeatmapRide.swift
//  mtb-rider
//
//  Lightweight model for heatmap visualization.
//  Contains only the data needed to render ride paths with speed-based colors.
//

import Foundation

struct HeatmapRide: Codable, Identifiable {
    let rideId: UUID
    let coordinates: [[Double]]  // Each point: [lng, lat, speed]

    var id: UUID { rideId }

    enum CodingKeys: String, CodingKey {
        case rideId = "ride_id"
        case coordinates
    }
}

struct HeatmapResponse: Codable {
    let success: Bool
    let rides: [HeatmapRide]
    let trails: [Trail]
    let searchCenter: SearchCenter
    let searchRadiusMeters: Double

    struct SearchCenter: Codable {
        let lng: Double
        let lat: Double
    }

    enum CodingKeys: String, CodingKey {
        case success
        case rides
        case trails
        case searchCenter = "search_center"
        case searchRadiusMeters = "search_radius_meters"
    }
}
