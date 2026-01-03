import SwiftUI
import Combine

@MainActor
class ProfileViewModel: ObservableObject {
    @Published var posts: [Post] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let apiService = APIService.shared

    enum FetchPolicy {
        case cached
        case force
    }

    func fetchRides(policy: FetchPolicy) async {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            posts = try await apiService.getMyRides(
                policy: policy == .force ? .force : .cached
            )
        } catch is CancellationError {
            return  // expected
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Failed to fetch rides: \(error)")
        }
    }
}

struct ProfileView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var rideService: RideService
    @StateObject private var viewModel = ProfileViewModel()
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
                    ProfileStatsView(posts: $viewModel.posts)
                        .padding(.horizontal)
                        .padding(.top)

                    // Recent Rides Section
                    if let currentUser = authService.currentUser {
                        RecentRidesSection(
                            posts: $viewModel.posts,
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
                await viewModel.fetchRides(policy: .force)
            }
            .task {
                await viewModel.fetchRides(policy: .cached)
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }
}

struct ProfileHeaderView: View {
    let user: User
    @State private var showingEditProfile = false

    var body: some View {
        VStack(spacing: 0) {
            // Cover/Background gradient
            LinearGradient(
                gradient: Gradient(colors: [.blue.opacity(0.6), .purple.opacity(0.6)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(height: 120)
            .overlay(alignment: .bottom) {
                // Profile Image overlapping the gradient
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
                .frame(width: 120, height: 120)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(Color(.systemBackground), lineWidth: 4)
                )
                .offset(y: 60)
            }

            // User Info
            VStack(spacing: 12) {
                Spacer()
                    .frame(height: 70)

                Text(user.fullName)
                    .font(.title)
                    .fontWeight(.bold)

                if let location = user.location {
                    HStack(spacing: 6) {
                        if let nationality = user.nationality, !nationality.isEmpty {
                            Text(countryFlag(for: nationality))
                                .font(.body)
                        }
                        Label(location, systemImage: "location.fill")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }

                if let bio = user.bio, !bio.isEmpty {
                    Text(bio)
                        .font(.callout)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .padding(.horizontal, 24)
                        .padding(.top, 4)
                }

                // Edit Profile Button
                Button {
                    showingEditProfile = true
                } label: {
                    HStack {
                        Image(systemName: "pencil")
                        Text("Edit Profile")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [.blue, .purple]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(10)
                }
                .padding(.horizontal, 40)
                .padding(.top, 8)
            }
            .padding(.bottom, 20)
        }
        .background(Color(.secondarySystemBackground))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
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

private func countryFlag(for countryName: String) -> String {
    // Find the country code for the given country name
    let countryCodes = NSLocale.isoCountryCodes

    for code in countryCodes {
        if let name = (Locale.current as NSLocale).localizedString(forCountryCode: code),
           name.lowercased() == countryName.lowercased() {
            // Convert country code to flag emoji
            let base: UInt32 = 127397
            var flag = ""
            for scalar in code.unicodeScalars {
                if let flagScalar = UnicodeScalar(base + scalar.value) {
                    flag.append(String(flagScalar))
                }
            }
            return flag
        }
    }

    return "🌍" // Default globe emoji if country not found
}

struct RecentRidesSection: View {
    @Binding var posts: [Post]
    let currentUser: User
    let onUserTap: (User) -> Void

    var body: some View {
        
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
