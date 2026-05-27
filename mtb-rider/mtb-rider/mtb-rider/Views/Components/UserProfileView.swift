import SwiftUI

struct UserProfileView: View {
    let user: User
    @Environment(\.dismiss) private var dismiss

    @State private var posts: [Post] = []
    @State private var currentUser: User?
    @State private var isLoading = false
    @State private var isFollowing = false
    @State private var errorMessage: String?
    @State private var showError = false

    var body: some View {

        return ScrollView {
                VStack(spacing: Spacing.xl) {
                    // Profile Header
                    VStack(spacing: Spacing.lg) {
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

                        VStack(spacing: Spacing.sm) {
                            Text(user.fullName)
                                .font(.title)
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
                                    .padding(.horizontal, Spacing.lg)
                            }
                            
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
                                        Text("\(streak) Day Streak")
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                    }
                                    .padding(.vertical, 4)
                                    .padding(.horizontal, 8)
                                    .background(Color.orange.opacity(0.1))
                                    .cornerRadius(8)
                                }
                                
                                if let rides = user.yearlyRides, rides > 0 {
                                    HStack(spacing: 4) {
                                        Image(systemName: "bicycle")
                                            .foregroundColor(.green)
                                        Text("\(rides) Rides this Year")
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                    }
                                    .padding(.vertical, 4)
                                    .padding(.horizontal, 8)
                                    .background(Color.green.opacity(0.1))
                                    .cornerRadius(8)
                                }
                            }
                        }

                        if let currentUser = currentUser, user.id != currentUser.id {
                            Button(isFollowing ? "Following" : "Follow") {
                                Task {
                                    await toggleFollow()
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(isFollowing ? .secondary : AppColors.accentPrimary)
                            .disabled(isLoading)
                        }
                    }
                    .padding(Spacing.lg)


                    // Stats
                    if !posts.isEmpty {
                        ProfileStatsView(posts: $posts, user: currentUser!)
                            .padding(.horizontal, Spacing.lg)
                    }

                    // Gear Section
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("Gear")
                            .font(.title2)
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        GearList(user: user, isEditing: false)
                    }
                    .padding(.horizontal, Spacing.lg)

                    // Recent Rides
                    Text("Recent Rides")
                        .font(.title2)
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal, Spacing.lg)

                    if currentUser != nil {
                        if isLoading {
                            ProgressView("Loading rides...")
                                .padding(Spacing.lg)
                        } else if posts.isEmpty {
                            VStack(spacing: Spacing.lg) {
                                Image(systemName: "bicycle")
                                    .font(.system(size: 40))
                                    .foregroundColor(.gray)
                                Text("No public rides")
                                    .font(.headline)
                                Text("This user hasn't shared any rides yet")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            .padding(Spacing.lg)
                        } else {
                            LazyVStack(spacing: Spacing.lg) {
                                ForEach($posts) { $post in
                                    FeedCardView(
                                        post: $post,
                                        currentUser: currentUser!,
                                        onUserTap: { _ in }
                                    )
                                }
                            }
                            .padding(.horizontal, Spacing.lg)
                        }
                    }

                    Spacer()
                }
            }
            .navigationTitle(user.fullName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .task {
                await loadInitialData()
            }
            .refreshable {
                await loadRides()
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") { showError = false }
            } message: {
                Text(errorMessage ?? "An error occurred")
            }
    }

    private func loadInitialData() async {
        do {
            currentUser = try await APIService.shared.getCurrentUser(policy: .force)
        } catch {
            print("❌ Failed to get current user: \(error)")
            return
        }

        // Don't check follow status for own profile
        guard user.id != currentUser?.id else {
            await loadRides()
            return
        }
        // Load follow status and rides in parallel
        async let followStatus: Void = checkFollowStatus()
        async let ridesData: Void = loadRides()
        _ = await (followStatus, ridesData)
    }

    private func checkFollowStatus() async {
        do {
            isFollowing = try await APIService.shared.checkIfFollowing(userId: user.id.uuidString)
        } catch {
            print("❌ Failed to check follow status: \(error)")
        }
    }

    private func loadRides() async {
        isLoading = true
        errorMessage = nil

        do {
            posts = try await APIService.shared.fetchUserRides(userId: user.id.uuidString)
        } catch {
            errorMessage = "Failed to load rides"
            showError = true
            print("❌ Error loading rides: \(error)")
        }

        isLoading = false
    }

    private func toggleFollow() async {
        // Optimistic update
        isFollowing.toggle()

        do {
            if isFollowing {
                try await APIService.shared.followUser(userId: user.id.uuidString)
            } else {
                try await APIService.shared.unfollowUser(userId: user.id.uuidString)
            }
        } catch {
            // Revert on error
            isFollowing.toggle()
            errorMessage = "Failed to update follow status"
            showError = true
            print("Follow toggle error: \(error)")
        }
    }
}

#Preview {
    UserProfileView(user: User.sample)
}
