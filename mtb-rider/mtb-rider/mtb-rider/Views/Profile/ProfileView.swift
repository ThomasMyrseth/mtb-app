import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var rideService: RideService
    @State private var posts: [Post] = []
    @State private var isLoading = true
    @State private var showingSettings = false
    

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 0) {
                    // Profile Header
                    if let user = authService.currentUser {
                        ProfileHeaderView(user: user)
                            .padding(.horizontal)
                            .padding(.top)
                    }

                    // Stats Section
                    ProfileStatsView(posts: $posts)
                        .padding(.horizontal)
                        .padding(.top)

                    // Recent Rides Section
                    if let currentUser = authService.currentUser {
                        RecentRidesSection(
                            posts: $posts,
                            currentUser: currentUser,
                            onUserTap: { _ in }
                        )
                        .padding(.horizontal)
                        .padding(.top)
                        .padding(.bottom)
                    }
                }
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
        }
    }

    private func loadRides() async {
        isLoading = true
        defer { isLoading = false }

        do {
            self.posts = try await APIService.shared.getMyRides()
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
    @Binding var posts: [Post]

    var body: some View {
        VStack(spacing: 12) {
            // Top row - Large featured stat
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "bicycle")
                        .font(.system(size: 32))
                        .foregroundColor(.blue)

                    Text("\(posts.count)")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.primary)

                    Text("Total Rides")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(ridesThisWeek(posts: posts))")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(.blue)

                    Text("This Week")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground))
            .cornerRadius(16)

            // Bottom row - Two smaller stats
            HStack(spacing: 12) {
                // Distance stat
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "location.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.green)

                    Text(formatTotalDistance(posts: posts))
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.primary)

                    Text("Distance")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemBackground))
                .cornerRadius(16)

                // Time stat
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.orange)

                    Text(formatTotalTime(posts: posts))
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.primary)

                    Text("Time")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemBackground))
                .cornerRadius(16)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(15)
    }
}


private func formatTotalDistance(posts :[Post]) -> String {
    var total :Double = 0
    for post in posts {
        total += (post.ride.totalDistance)
    }
    return String(format: "%.1f km", total / 1000)
}

private func formatTotalTime(posts :[Post]) -> String {
    var total :Double = 0
    for post in posts {
        total += post.ride.totalDuration
    }
    let hours = Int(total) / 3600
    return "\(hours)h"
}

private func ridesThisWeek(posts: [Post]) -> Int {
    let calendar = Calendar.current
    let now = Date()
    guard let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) else {
        return 0
    }

    return posts.filter { post in
        guard let startTime = post.ride.startTime else { return false }
        return startTime >= weekStart && startTime <= now
    }.count
}

struct RecentRidesSection: View {
    @Binding var posts: [Post]
    let currentUser: User
    let onUserTap: (User) -> Void

    var body: some View {
        print("received posts: \(posts)")
        
        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Recent Rides")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()
            }

            if posts.isEmpty {
                EmptyRidesView()
            } else {
                LazyVStack(spacing: 16) {
                    ForEach($posts) { $post in
                        FeedCardView(
                            post: $post, currentUser: currentUser, onUserTap: onUserTap
                        )
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(12)
                        .padding(.bottom, 12)
                    }
                }
            }
        }
        .padding()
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
