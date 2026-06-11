import SwiftUI
import Combine
import WidgetKit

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
        
        await MainActor.run {
            self.updateWidgetData()
        }
    }
    
    private func updateWidgetData() {
        let totalDist = posts.reduce(0) { $0 + $1.ride.totalDistance }
        
        let calendar = Calendar.current
        let now = Date()
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) ?? now
        
        let weeklyDist = posts.filter { post in
            guard let startTime = post.ride.startTime else { return false }
            return startTime >= weekStart && startTime <= now
        }.reduce(0) { $0 + $1.ride.totalDistance }
        
        let systemStr = UserDefaults.standard.string(forKey: "unitSystem") ?? UnitSystem.metric.rawValue
        
        if let sharedDefaults = UserDefaults(suiteName: SharedDefaults.appGroup) {
            sharedDefaults.set(totalDist, forKey: SharedDefaults.totalDistanceMetersKey)
            sharedDefaults.set(weeklyDist, forKey: SharedDefaults.weeklyDistanceMetersKey)
            sharedDefaults.set(systemStr, forKey: SharedDefaults.unitSystemKey)
            print("✅ Updated widget data: Total: \(totalDist)m, Weekly: \(weeklyDist)m")
            WidgetCenter.shared.reloadAllTimelines()
        } else {
            print("❌ Failed to load Shared UserDefaults. Check App Group configuration.")
        }
    }
}

struct ProfileView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var rideService: RideService
    @StateObject private var viewModel = ProfileViewModel()
    @State private var showingSettings = false
    @State private var showingGear = false
    @State private var showingCreateCompetition = false
    @State private var showingMyCompetitions = false
    @State private var pendingRides: [Ride] = []
    @State private var isUploadingPending = false
    @State private var selectedPendingRide: Ride?

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if !pendingRides.isEmpty {
                    Button(action: {
                        if let firstPending = pendingRides.first {
                            selectedPendingRide = firstPending
                        }
                    }) {
                        HStack {
                            Image(systemName: "icloud.and.arrow.up")

                            Text(isUploadingPending
                                 ? "Uploading..."
                                 : "You have \(pendingRides.count) pending ride\(pendingRides.count == 1 ? "" : "s"). Tap to upload.")
                                .fontWeight(.semibold)

                            Spacer()

                            if isUploadingPending {
                                ProgressView()
                                    .tint(.white)
                            }
                        }
                        .padding()
                        .background(AppColors.warning)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                        .padding(.horizontal, Spacing.lg)
                        .padding(.top, Spacing.md)
                    }
                }

                ScrollView {
                LazyVStack(spacing: 0) {
                    // Profile Header
                    if let user = authService.currentUser {
                        ProfileHeaderView(user: user)
                            .padding(.horizontal, Spacing.lg)
                            .padding(.top, Spacing.lg)
                        
                        Spacer()
                        
                        // Badges and Streaks
                        HStack(spacing: Spacing.md) {
                            if let badges = user.badges, !badges.isEmpty {
                                Text(badges.joined())
                                    .font(.title2)
                            }
                            
                            if let streak = user.streak, streak > 0 {
                                HStack(spacing: 4) {
                                    Image(systemName: "flame.fill")
                                        .foregroundColor(.orange)
                                    Text("\(streak)")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                }
                                .padding(.vertical, 4)
                                .padding(.horizontal, 8)
                                .background(Color.orange.opacity(0.1))
                                .cornerRadius(8)
                            }
                        }
                        
                        // Stats Section
                        ProfileStatsView(posts: $viewModel.posts, user: user)
                            .padding(.horizontal, Spacing.lg)
                            .padding(.top, Spacing.lg)

                        // Create Competition button
                        Button(action: { showingCreateCompetition = true }) {
                            HStack {
                                Image(systemName: "flag.checkered")
                                    .foregroundColor(.white)
                                Text("Create Competition")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.7))
                            }
                            .padding(Spacing.cardPadding)
                            .background(AppColors.accentPrimary)
                            .cornerRadius(Spacing.radiusLarge)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, Spacing.lg)
                        .padding(.top, Spacing.md)

                        // My Competitions button
                        Button(action: { showingMyCompetitions = true }) {
                            HStack {
                                Image(systemName: "list.bullet.clipboard")
                                    .foregroundColor(AppColors.accentPrimary)
                                Text("My Competitions")
                                    .fontWeight(.semibold)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(Spacing.cardPadding)
                            .background(AppColors.backgroundSecondary)
                            .cornerRadius(Spacing.radiusLarge)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, Spacing.lg)
                        .padding(.top, Spacing.sm)

                        // Gear button
                        Button(action: { showingGear = true }) {
                            HStack {
                                Image(systemName: "bicycle")
                                    .foregroundColor(AppColors.accentPrimary)
                                Text("My Gear")
                                    .fontWeight(.semibold)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(Spacing.cardPadding)
                            .background(AppColors.backgroundSecondary)
                            .cornerRadius(Spacing.radiusLarge)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, Spacing.lg)
                        .padding(.top, Spacing.md)

                        RecentRidesSection(
                            posts: $viewModel.posts,
                            currentUser: user,
                            onUserTap: { _ in }
                        )
                        .padding(.horizontal, Spacing.lg)
                        .padding(.top, Spacing.lg)
                        .padding(.bottom, Spacing.lg)
                    } else {
                        VStack {
                            Spacer()
                            ProgressView("Loading Profile...")
                                .padding()
                            Spacer()
                        }
                        .frame(maxWidth: .infinity, minHeight: 400)
                    }
                }
                }
                .refreshable {
                    await viewModel.fetchRides(policy: .force)
                    do {
                        pendingRides = try await rideService.getPendingRides()
                    } catch {
                        print("Error getting pending rides: \(error)")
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
            .task {
                await viewModel.fetchRides(policy: .cached)
                do {
                    pendingRides = try await rideService.getPendingRides()
                } catch {
                    print("Error getting pending rides: \(error)")
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .invalidateAllCaches)) { _ in
                Task {
                    await viewModel.fetchRides(policy: .force)
                    try? await APIService.shared.getCurrentUser(policy: .force)
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showingCreateCompetition) {
                CreateCompetitionView()
            }
            .sheet(isPresented: $showingMyCompetitions) {
                MyCompetitionsView()
            }
            .sheet(isPresented: $showingGear) {
                if let user = authService.currentUser {
                    NavigationView {
                        ScrollView {
                            GearList(user: user, isEditing: true)
                                .padding(Spacing.lg)
                        }
                        .navigationTitle("My Gear")
                        .navigationBarTitleDisplayMode(.large)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { showingGear = false }
                            }
                        }
                    }
                }
            }
            .fullScreenCover(item: $selectedPendingRide, onDismiss: {
                Task {
                    do {
                        pendingRides = try await rideService.getPendingRides()
                        await viewModel.fetchRides(policy: .force)
                    } catch {
                        print("Error refreshing pending rides: \(error)")
                    }
                }
            }) { ride in
                EndRideView(ride: ride, isPendingUpload: true)
            }
        }
    }
}

struct ProfileHeaderView: View {
    let user: User
    @State private var showingEditProfile = false

    var body: some View {
        VStack(spacing: 0) {
            // Cover/Background photo
            ZStack {
                if let coverUrl = user.coverImageUrl, let url = URL(string: coverUrl) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        gradientBackground
                    }
                } else {
                    gradientBackground
                }
            }
            .frame(height: 120)
            .clipped()
            .overlay(alignment: .bottom) {
                // Profile Image overlapping the gradient
                AsyncImage(url: URL(string: user.profileImageUrl ?? "")) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle()
                        .fill(AppColors.accentPrimary.gradient)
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
            VStack(spacing: Spacing.md) {
                Spacer()
                    .frame(height: 70)

                Text(user.fullName)
                    .font(.title)
                    .fontWeight(.bold)

                if let location = user.location {
                    HStack(spacing: Spacing.xs) {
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
                        .padding(.horizontal, Spacing.xxl)
                        .padding(.top, Spacing.xs)
                }
            }
            .padding(.bottom, Spacing.xl)
        }
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusXLarge)
        .shadow(
            color: .black.opacity(Spacing.shadowOpacity),
            radius: Spacing.shadowRadius,
            x: 0,
            y: Spacing.shadowY
        )
        .sheet(isPresented: $showingEditProfile) {
            EditProfileView(user: user)
        }
    }

    private var gradientBackground: some View {
        LinearGradient(
            gradient: Gradient(colors: [
                AppColors.accentPrimary.opacity(0.6),
                AppColors.accentSecondary.opacity(0.6)
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct ProfileStatsView: View {
    @Binding var posts: [Post]
    let user: User

    var body: some View {
        VStack(spacing: Spacing.md) {
            // Top row - Large featured stat
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Image(systemName: "bicycle")
                        .font(.system(size: 28))
                        .foregroundColor(AppColors.accentPrimary)
                        .frame(width: 52, height: 52)
                        .background(AppColors.accentPrimary.opacity(0.12))
                        .clipShape(Circle())

                    Text("\(user.totalRides ?? posts.count)")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.primary)

                    Text("Total Rides")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: Spacing.xs) {
                    Text("\(ridesThisWeek(posts: posts))")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(AppColors.accentPrimary)

                    Text("This Week")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(Spacing.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColors.accentPrimary.opacity(0.07))
            .cornerRadius(Spacing.radiusLarge)

            // Bottom row - Two smaller stats
            HStack(spacing: Spacing.md) {
                // Distance stat
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Image(systemName: "location.fill")
                        .font(.system(size: 20))
                        .foregroundColor(AppColors.iconLocation)
                        .frame(width: 44, height: 44)
                        .background(AppColors.iconLocation.opacity(0.12))
                        .clipShape(Circle())

                    Text(formatTotalDistance(posts: posts))
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.primary)

                    Text("Distance")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(Spacing.cardPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppColors.iconLocation.opacity(0.07))
                .cornerRadius(Spacing.radiusLarge)

                // Time stat
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 20))
                        .foregroundColor(AppColors.iconClock)
                        .frame(width: 44, height: 44)
                        .background(AppColors.iconClock.opacity(0.12))
                        .clipShape(Circle())

                    Text(formatTotalTime(posts: posts))
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.primary)

                    Text("Time")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(Spacing.cardPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppColors.iconClock.opacity(0.07))
                .cornerRadius(Spacing.radiusLarge)
            }
        }
        .padding(Spacing.cardPadding)
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusLarge)
    }
}


private func formatTotalDistance(posts :[Post]) -> String {
    var total :Double = 0
    for post in posts {
        total += (post.ride.totalDistance)
    }
    let systemStr = UserDefaults.standard.string(forKey: "unitSystem") ?? UnitSystem.metric.rawValue
    let system = UnitSystem(rawValue: systemStr) ?? .metric
    return UnitConverter.formatDistance(total, system: system)
}

private func formatTotalTime(posts :[Post]) -> String {
    var total :Double = 0
    for post in posts {
        let startTime = post.ride.startTime
        let endTime = post.ride.endTime
        guard let startTime = post.ride.startTime,
              let endTime = post.ride.endTime else {
            continue
        }
        let timeInterval :TimeInterval = endTime.timeIntervalSince(startTime)
        total += timeInterval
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

        return VStack(alignment: .center, spacing: Spacing.lg) {
            HStack(alignment: .center) {
                Text("Recent Rides")
                    .font(.title2)
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if posts.isEmpty {
                EmptyRidesView()
            } else {
                LazyVStack(spacing: Spacing.lg) {
                    ForEach($posts) { $post in
                        FeedCardView(
                            post: $post, currentUser: currentUser, onUserTap: onUserTap
                        )
                        .background(AppColors.backgroundSecondary)
                        .cornerRadius(Spacing.radiusMedium)
                        .padding(.bottom, Spacing.md)
                    }
                }
            }
        }
        .padding(Spacing.lg)
    }
}

struct RideRowView: View {
    let ride: Ride
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(ride.title)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(ride.startTime ?? Date(), style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: Spacing.xs) {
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
            .padding(Spacing.lg)
            .background(Color(.systemBackground))
            .cornerRadius(Spacing.radiusMedium)
        }
        .buttonStyle(.plain)
    }
}

struct EmptyRidesView: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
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
        .padding(.vertical, Spacing.xxxl)
    }
}

#Preview {
    ProfileView()
        .environmentObject(AuthService.shared)
        .environmentObject(RideService.shared)
}
