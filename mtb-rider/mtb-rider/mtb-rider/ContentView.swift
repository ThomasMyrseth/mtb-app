//
//  ContentView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 23/09/2025.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var newLocationManager: NewLocationManager
    @EnvironmentObject var networkMonitor: NetworkMonitor

    var body: some View {
        Group {
            if authService.isLoading {
                // Show loading screen while checking authentication
                LoadingView()
            } else if authService.isAuthenticated {
                MainTabView()
            } else {
                AuthenticationView()
            }
        }
        .animation(.easeInOut, value: authService.isAuthenticated)
    }
}

private struct TrailReviewSheetData: Identifiable {
    let id = UUID()
    let trails: [Trail]
}

struct MainTabView: View {
    @State private var selectedTab = 0
    @EnvironmentObject var networkMonitor: NetworkMonitor
    @EnvironmentObject var rideService: RideService
    @ObservedObject private var pushManager = PushNotificationManager.shared

    @State private var trailReviewSheetData: TrailReviewSheetData?
    @State private var unmappedLapContext: RideUploadContext?

    var body: some View {
        Group {
            if networkMonitor.isConnected {
                TabView(selection: $selectedTab) {
                    FeedView()
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Feed")
                }
                .tag(0)

            RecordView()
                .tabItem {
                    Image(systemName: "record.circle.fill")
                    Text("Record")
                }
                .tag(1)

            ProfileView()
                .tabItem {
                    Image(systemName: "person.fill")
                    Text("Profile")
                }
                .tag(2)

            LeaderboardView()
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("Leaderboard")
                }
                .tag(4)

            HeatmapView()
                .tabItem {
                    Image(systemName: "map.fill")
                    Text("Heatmap")
                }
                .tag(5)
        }
        .accentColor(AppColors.accentPrimary)
            } else {
                RecordView()
            }
        }
        .sheet(item: $trailReviewSheetData) { data in
            PostRideTrailReviewView(trails: data.trails, preloadedImages: [], preloadedVideoURLs: []) {
                trailReviewSheetData = nil
            }
        }
        .sheet(item: $unmappedLapContext) { context in
            NavigationView {
                MakeNewTrailView(context: context, onFinished: {
                    unmappedLapContext = nil
                })
            }
        }
        .onChange(of: pushManager.pendingNotificationAction) { _, action in
            guard let action else { return }
            pushManager.pendingNotificationAction = nil
            Task { await handleNotificationAction(action) }
        }
    }

    @MainActor
    private func handleNotificationAction(_ action: NotificationAction) async {
        switch action {
        case .trailReviewReady(_, let trailIds):
            var trails: [Trail] = []
            for id in trailIds {
                if let trail = try? await APIService.shared.fetchTrail(trailId: id) {
                    trails.append(trail)
                }
            }
            if !trails.isEmpty {
                trailReviewSheetData = TrailReviewSheetData(trails: trails)
            }

        case .trailsNeedMapping(let rideId):
            do {
                let unmappedRide :Ride = try await APIService.shared.fetchUnmappedLaps(rideId: rideId)
                print("Unmapped laps for rideId: \(rideId): \(unmappedRide)")
                let rideData = try await DatabaseService.shared.getRideData(rideId: rideId)
                unmappedLapContext = RideUploadContext(
                    title: unmappedRide.title,
                    description: unmappedRide.description ?? "",
                    isPublic: unmappedRide.isPublic,
                    imageUris: unmappedRide.images,
                    uploadedImageUrls: [],
                    ride: unmappedRide,
                    rideData: rideData,
                    unmappedLaps: unmappedRide.unmappedLaps ?? [],
                    detectedTrailIds: [],
                    totalAirtime: unmappedRide.totalAirtime ?? 0,
                    totalDistance: unmappedRide.totalDistance ?? 0,
                    topSpeed: unmappedRide.topSpeed ?? 0
                )
            } catch {
                print("❌ Failed to load unmapped laps for ride \(rideId): \(error)")
            }

        case .newPost:
            selectedTab = 0
        }
    }
}

struct AuthenticationView: View {

    var body: some View {
        NavigationView {
            LoginView()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthService.shared)
        .environmentObject(NewLocationManager.shared)
        .environmentObject(RideService.shared)
        .environmentObject(DatabaseService.shared)
        .environmentObject(NetworkMonitor.shared)
}
