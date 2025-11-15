//
//  LeaderBoardTrailView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 15/11/2025.
//
import SwiftUI

struct LeaderBoardTrailView: View {
    let trailId: String
    let trailName: String
    
    @State private var trailInfo: LeaderboardTrailInfo?
    @State private var isLoading = false
    @State private var errorMessage: String?

    private func fetchLeaderboard() async {
        isLoading = true
        errorMessage = nil
        
        do {
            trailInfo = try await APIService.shared.fetchTrailLeaderboardInfo(trailId: trailId, limit: 100)
        } catch {
            errorMessage = error.localizedDescription
            print("Error: \(error)")
        }
        
        isLoading = false
    }
    
    var body: some View {
        VStack {
            if isLoading {
                ProgressView("Loading leaderboard...")
            } else if let errorMessage = errorMessage {
                Text("Error: \(errorMessage)")
                    .foregroundColor(.red)
            } else if let trailInfo = trailInfo {
                LoadedLeaderBoardTrailView(trailInfo: trailInfo)
            }
        }
        .task {
            await fetchLeaderboard()
        }
    }
}

private struct LoadedLeaderBoardTrailView: View {
    let trailInfo: LeaderboardTrailInfo

    var fastestPost: Post? {
        trailInfo.rides.first { $0.id == trailInfo.bestTimeRideId }
    }
    
    var body: some View {
        VStack(alignment: .center, spacing: 16) {
            // Header info
            Text(trailInfo.trail.name)
                .fontWeight(.bold)
            
            if let myPosition = trailInfo.myPosition {
                Text("Me: \(myPosition) place")
                    .font(.caption)
            }
            
            if let myTimeMs = trailInfo.myTimeMs,
               let bestTimeMs = trailInfo.bestTimeMs {
                Text("Me: \(convertMsToHoursMinutesSeconds(ms: myTimeMs)) | Worldwide: \(convertMsToHoursMinutesSeconds(ms: bestTimeMs))")
                    .font(.caption2)
            }
            
            Spacer()
            
            // Map of the trail
            if let firstRide = trailInfo.rides.first {
                FeedMapView(rideData: firstRide.rideData)
            }
            
            // Ride charts
            if let myRide = trailInfo.myRide {
                Text("My run")
                RideChart(rideData: myRide.rideData)
            }
            
            if let fastestPost = fastestPost {
                Text("Best run by \(fastestPost.user.firstname) \(fastestPost.user.lastname)")
                RideChart(rideData: fastestPost.rideData)
            }
        }
    }
}
