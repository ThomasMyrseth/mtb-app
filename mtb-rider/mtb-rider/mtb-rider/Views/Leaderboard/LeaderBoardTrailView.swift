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
    @EnvironmentObject var authService: AuthService
    @Environment(\.colorScheme) var colorScheme

    @State private var showUserProfile = false
    @State private var selectedUser: User?
    @State private var fastestPost: Post?
    @State private var fullScreenMap = false

    init(trailInfo: LeaderboardTrailInfo) {
        self.trailInfo = trailInfo
        _fastestPost = State(initialValue: trailInfo.rides.first { $0.id == trailInfo.bestTimeRideId })
    }

    private func positionIcon(for position: Int) -> String {
        switch position {
        case 1: return "🥇"
        case 2: return "🥈"
        case 3: return "🥉"
        default: return ""
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header Section
                VStack(spacing: 12) {
                    Text(trailInfo.trail.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)

                    // My Position Card
                    if let myPosition = trailInfo.myPosition {
                        HStack(spacing: 8) {
                            if myPosition <= 3 {
                                Text(positionIcon(for: myPosition))
                                    .font(.title3)
                            } else {
                                Image(systemName: "person.fill")
                                    .foregroundColor(.blue)
                            }

                            Text("Your Position:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            Text("#\(myPosition)")
                                .font(.title3)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }

                    // Times Comparison Card
                    if let myTimeMs = trailInfo.myTimeMs,
                       let bestTimeMs = trailInfo.bestTimeMs {
                        VStack(spacing: 8) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Your Time")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(convertMsToHoursMinutesSeconds(ms: myTimeMs))
                                        .font(.headline)
                                        .fontWeight(.semibold)
                                }

                                Spacer()

                                Divider()
                                    .frame(height: 30)

                                Spacer()

                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("Best Time")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    HStack(spacing: 4) {
                                        Image(systemName: "crown.fill")
                                            .font(.caption)
                                            .foregroundColor(.yellow)
                                        Text(convertMsToHoursMinutesSeconds(ms: bestTimeMs))
                                            .font(.headline)
                                            .fontWeight(.semibold)
                                    }
                                }
                            }
                        }
                        .padding(16)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)

                // Map Section
                if let firstRide = trailInfo.rides.first {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Trail Map")
                            .font(.headline)
                            .padding(.horizontal)

                        ZStack(alignment: .topTrailing) {
                            FeedMapView(rideData: firstRide.rideData)
                                .frame(height: fullScreenMap ? 500 : 250)
                                .cornerRadius(12)

                            // Fullscreen toggle button
                            Button(action: {
                                self.fullScreenMap.toggle()
                            }) {
                                Image(systemName: fullScreenMap ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                                    .padding(8)
                                    .background(Color.black.opacity(0.6))
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                            }
                            .padding(8)
                        }
                        .padding(.horizontal)
                    }
                }

                // My Run Section
                if let myRide = trailInfo.myRide {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "chart.xyaxis.line")
                                .foregroundColor(.blue)
                            Text("Your Run")
                                .font(.headline)
                            Spacer()
                        }
                        .padding(.horizontal)

                        // Ride Stats
                        RideStatsView(ride: myRide.ride)
                            .padding(.horizontal)

                        // Ride Description
                        if let description = myRide.ride.description, !description.isEmpty {
                            Text(description)
                                .font(.body)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                        }

                        RideChart(rideData: myRide.rideData)
                            .padding(.horizontal)
                    }
                    .padding(.vertical, 12)
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                    .padding(.horizontal)
                }

                // Best Run Section
                if fastestPost != nil, let currentUser = authService.currentUser {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "crown.fill")
                                .foregroundColor(.yellow)
                            Text("Best Run")
                                .font(.headline)
                            Spacer()
                        }
                        .padding(.horizontal)

                        FeedCardView(
                            post: Binding(
                                get: { fastestPost! },
                                set: { fastestPost = $0 }
                            ),
                            currentUser: currentUser,
                            onUserTap: { user in
                                selectedUser = user
                                showUserProfile = true
                            }
                        )
                    }
                    .padding(.vertical, 12)
                    .background(colorScheme == .dark
                        ? Color.black
                        : Color.white
                    )
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                    .padding(.horizontal)
                }

                Spacer(minLength: 20)
            }
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $showUserProfile) {
            if let user = selectedUser {
                UserProfileView(user: user)
            }
        }
    }
}
