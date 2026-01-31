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
        print("🔵 UserProfileView body rendering for user: \(user.fullName)")
        print("🔵 currentUser: \(currentUser?.fullName ?? "nil")")
        print("🔵 posts count: \(posts.count)")
        print("🔵 isLoading: \(isLoading)")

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

                    // Recent Rides
                    Text("Recent Rides")
                        .font(.title2)
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Spacing.lg)

                    if currentUser != nil {
                        if isLoading {
                            let _ = print("🔵 Rendering: Loading spinner")
                            ProgressView("Loading rides...")
                                .padding(Spacing.lg)
                        } else if posts.isEmpty {
                            let _ = print("🔵 Rendering: Empty state (no rides)")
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
                            let _ = print("🔵 Rendering: \(posts.count) ride cards")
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
                print("🟢 .task modifier triggered")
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
        print("🟢 loadInitialData STARTED for user: \(user.fullName)")

        // Fetch current user first
        do {
            print("🟢 Fetching current user...")
            currentUser = try await APIService.shared.getCurrentUser(policy: .force)
            print("🟢 Current user fetched: \(currentUser?.fullName ?? "nil")")
        } catch {
            print("❌ Failed to get current user: \(error)")
            return
        }

        // Don't check follow status for own profile
        guard user.id != currentUser?.id else {
            print("🟢 This is user's own profile, only loading rides")
            await loadRides()
            print("🟢 loadInitialData COMPLETED (own profile)")
            return
        }

        print("🟢 Loading follow status and rides in parallel...")
        // Load follow status and rides in parallel
        async let followStatus: Void = checkFollowStatus()
        async let ridesData: Void = loadRides()
        _ = await (followStatus, ridesData)
        print("🟢 loadInitialData COMPLETED (other user's profile)")
    }

    private func checkFollowStatus() async {
        print("🟡 checkFollowStatus STARTED")
        do {
            isFollowing = try await APIService.shared.checkIfFollowing(userId: user.id.uuidString)
            print("🟡 Follow status: \(isFollowing)")
        } catch {
            print("❌ Failed to check follow status: \(error)")
        }
    }

    private func loadRides() async {
        print("🟠 loadRides STARTED for userId: \(user.id.uuidString)")
        isLoading = true
        errorMessage = nil

        do {
            print("🟠 Calling fetchUserRides API...")
            posts = try await APIService.shared.fetchUserRides(userId: user.id.uuidString)
            print("🟠 Fetched \(posts.count) rides")
        } catch {
            errorMessage = "Failed to load rides"
            showError = true
            print("❌ Error loading rides: \(error)")
        }

        isLoading = false
        print("🟠 loadRides COMPLETED")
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
