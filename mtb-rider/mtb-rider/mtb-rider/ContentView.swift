//
//  ContentView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 23/09/2025.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var locationManager: LocationManager

    var body: some View {
        Group {
            if authService.isAuthenticated {
                MainTabView()
                    .onAppear {
                        locationManager.requestLocationPermission()
                    }
            } else {
                AuthenticationView()
            }
        }
        .animation(.easeInOut, value: authService.isAuthenticated)
    }
}

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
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

            FriendsView()
                .tabItem {
                    Image(systemName: "person.2.fill")
                    Text("Friends")
                }
                .tag(3)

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
        .accentColor(.blue)
    }
}

struct AuthenticationView: View {
    @State private var showingLogin = true

    var body: some View {
        NavigationView {
            if showingLogin {
                LoginView(showingSignUp: $showingLogin)
            } else {
                SignUpView(showingLogin: $showingLogin)
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthService.shared)
        .environmentObject(LocationManager.shared)
        .environmentObject(RideService.shared)
        .environmentObject(DatabaseService.shared)
}
