import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var rideService: RideService
    @State private var rides: [Ride] = []
    @State private var isLoading = false
    @State private var showingSettings = false
    @State private var showingRideDetail = false
    @State private var selectedRide: Ride?

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 20) {
                    // Profile Header
                    if let user = authService.currentUser {
                        ProfileHeaderView(user: user)
                    }

                    // Stats Section
                    ProfileStatsView(rides: rides)

                    // Recent Rides Section
                    RecentRidesSection(rides: rides) { ride in
                        selectedRide = ride
                        showingRideDetail = true
                    }
                }
                .padding()
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Settings") {
                        showingSettings = true
                    }
                }
            }
            .refreshable {
                await loadRides()
            }
            .onAppear {
                Task {
                    await loadRides()
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showingRideDetail) {
                if let ride = selectedRide {
                    RideDetailView(ride: ride)
                }
            }
        }
    }

    private func loadRides() async {
        isLoading = true
        defer { isLoading = false }

        do {
            rides = try await rideService.getAllRides()
        } catch {
            print("❌ Failed to load rides: \(error)")
        }
    }
}

struct ProfileHeaderView: View {
    let user: User
    @State private var showingEditProfile = false

    var body: some View {
        VStack(spacing: 16) {
            // Profile Image
            AsyncImage(url: URL(string: user.profileImageUrl ?? "")) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle()
                    .fill(Color.blue.gradient)
                    .overlay {
                        Text(user.initials)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                    }
            }
            .frame(width: 100, height: 100)
            .clipShape(Circle())

            // User Info
            VStack(spacing: 8) {
                Text(user.fullName)
                    .font(.title2)
                    .fontWeight(.bold)

                if let location = user.location {
                    Label(location, systemImage: "location")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                if let bio = user.bio {
                    Text(bio)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }

            // Edit Profile Button
            Button("Edit Profile") {
                showingEditProfile = true
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(15)
        .sheet(isPresented: $showingEditProfile) {
            EditProfileView(user: user)
        }
    }
}

struct ProfileStatsView: View {
    let rides: [Ride]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Statistics")
                .font(.title2)
                .fontWeight(.bold)

            HStack(spacing: 20) {
                StatCard(
                    title: "Total Rides",
                    value: "\(completedRides.count)",
                    icon: "bicycle"
                )

                StatCard(
                    title: "Distance",
                    value: formatTotalDistance(),
                    icon: "location"
                )

                StatCard(
                    title: "Time",
                    value: formatTotalTime(),
                    icon: "clock"
                )
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(15)
    }

    private var completedRides: [Ride] {
        rides.filter { $0.status == .completed }
    }

    private func formatTotalDistance() -> String {
        let total = completedRides.reduce(0) { $0 + $1.totalDistance }
        return String(format: "%.1f km", total / 1000)
    }

    private func formatTotalTime() -> String {
        let total = completedRides.reduce(0) { $0 + $1.totalDuration }
        let hours = Int(total) / 3600
        return "\(hours)h"
    }
}

struct RecentRidesSection: View {
    let rides: [Ride]
    let onRideSelected: (Ride) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Recent Rides")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                if !rides.isEmpty {
                    NavigationLink("View All") {
                        AllRidesView(rides: rides)
                    }
                    .font(.subheadline)
                }
            }

            if rides.isEmpty {
                EmptyRidesView()
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(Array(rides.prefix(5))) { ride in
                        RideRowView(ride: ride) {
                            onRideSelected(ride)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(15)
    }
}

struct RideRowView: View {
    let ride: Ride
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(ride.title)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(ride.startTime ?? Date(), style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(ride.formattedDistance)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)

                    Text(ride.formattedDuration)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(10)
        }
        .buttonStyle(.plain)
    }
}

struct EmptyRidesView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "bicycle")
                .font(.system(size: 40))
                .foregroundColor(.gray)

            Text("No rides yet")
                .font(.headline)
                .foregroundColor(.primary)

            Text("Start recording your first ride!")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 30)
    }
}

#Preview {
    ProfileView()
        .environmentObject(AuthService.shared)
        .environmentObject(RideService.shared)
}
