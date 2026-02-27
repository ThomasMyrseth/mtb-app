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

struct MainTabView: View {
    @State private var selectedTab = 0
    @EnvironmentObject var networkMonitor: NetworkMonitor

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
