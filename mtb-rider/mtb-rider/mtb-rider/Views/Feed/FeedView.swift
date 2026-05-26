import SwiftUI
import Combine

struct FeedView: View {
    @StateObject private var viewModel = FeedViewModel()
    @State private var showingSearch = false
    @Namespace private var searchNamespace
    @State private var selectedUser: User?
    @State private var currentUser: User?

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 4) {
                        Text("Issues with the app?")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                        Link("Email us on thomas@singletrackmtb.app", destination: URL(string: "mailto:thomas@singletrackmtb.app")!)
                            .font(.footnote)
                    }
                    .padding(.horizontal, Spacing.lg)
                    .padding(.top, Spacing.md)

                    // Search bar
                    SearchBarView(namespace: searchNamespace) {
                        withAnimation(.spring()) {
                            showingSearch = true
                        }
                    }
                    .padding(.horizontal, Spacing.lg)
                    .padding(.top, Spacing.lg)

                    // Feed type toggle
                    Picker("Feed Type", selection: $viewModel.selectedFeedType) {
                        ForEach(FeedType.allCases, id: \.self) { feedType in
                            Text(feedType.rawValue).tag(feedType)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, Spacing.lg)
                    .padding(.top, Spacing.md)
                    .onChange(of: viewModel.selectedFeedType) { oldValue, newValue in
                        Task {
                            await viewModel.changeFeedType(to: newValue)
                        }
                    }

                    // Posts content
                    LazyVStack(spacing: Spacing.lg) {
                    if let user = currentUser {
                        // Latest post
                        if let latestPost = viewModel.myLatestPost {
                            FeedCardView(post: Binding(
                                get: { latestPost },
                                set: { viewModel.myLatestPost = $0 },
                            ), currentUser: user) { tappedUser in
                                Task {
                                    do {
                                        let fullUser = try await APIService.shared.fetchUser(
                                            id: tappedUser.id.uuidString
                                        )
                                        await MainActor.run {
                                            selectedUser = fullUser
                                        }
                                    } catch {
                                        print("❌ Failed to fetch user:", error)
                                    }
                                }
                            }
                            .padding(.horizontal, Spacing.lg)
                        }
                        
                        Divider()
                            .frame(height: 2)       // Thickness of the line
                            .background(AppColors.accentPrimary)  // Color of the line
                            .padding(.horizontal)   // Optional padding on sides
                        
                        // Other posts
                        ForEach(Array(viewModel.posts.enumerated()), id: \.element.id) { index, _ in
                            FeedCardView(post: $viewModel.posts[index], currentUser: user) { tappedUser in
                                Task {
                                    do {
                                        let fullUser = try await APIService.shared.fetchUser(
                                            id: tappedUser.id.uuidString
                                        )
                                        await MainActor.run {
                                            selectedUser = fullUser
                                        }
                                    } catch {
                                        print("❌ Failed to fetch user:", error)
                                    }
                                }
                            }
                            .padding(.horizontal, Spacing.lg)
                        }
                    }

                    // Loading / empty states
                    if viewModel.isLoading {
                        ProgressView("Loading posts...")
                            .padding(Spacing.lg)
                    } else if viewModel.posts.isEmpty {
                        EmptyFeedView()
                            .padding(Spacing.lg)
                    }
                }
                .padding(.top, Spacing.lg)
                }
            }
            .refreshable {
                await viewModel.refreshFeed()
            }
            .onAppear {
                Task {
                    do {
                        currentUser = try await APIService.shared.getCurrentUser()
                        await viewModel.loadFeed()
                    } catch {
                        print("❌ Failed to get current user: \(error)")
                    }
                }
            }
            .sheet(item: $selectedUser) { user in
                NavigationView {
                    UserProfileView(user: user)
                }
            }
        }
        .overlay {
            if showingSearch {
                SearchOverlayView(
                    namespace: searchNamespace,
                    isPresented: $showingSearch,
                    selectedUser: $selectedUser,
                )
                .zIndex(100)
            }
        }
    }

    struct EmptyFeedView: View {
        var body: some View {
            VStack(spacing: Spacing.xl) {
                Image(systemName: "bicycle")
                    .font(.system(size: 60))
                    .foregroundColor(.gray)

                Text("No rides to show")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("Follow other riders or record your own ride to see content here!")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Spacing.lg)
            }
            .padding(.vertical, 60)
        }
    }
}

@MainActor
class FeedViewModel: ObservableObject {
    @Published var posts: [Post] = []
    @Published var myLatestPost :Post? = nil
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var selectedFeedType: FeedType = .global

    private let apiService = APIService.shared

    func loadFeed() async {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        do {
            print("loading feed type: \(selectedFeedType)")
            let res = try await apiService.fetchFeed(type: selectedFeedType, policy: .cached)
            self.posts = res.posts
            self.myLatestPost = res.myLatestPost
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Failed to load feed: \(error)")
        }

        isLoading = false
    }

    func refreshFeed() async {
        isLoading = true
        errorMessage = nil

        do {
            let res = try await apiService.fetchFeed(type: selectedFeedType, policy: .force)
            self.posts = res.posts
            self.myLatestPost = res.myLatestPost
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Failed to refresh feed: \(error)")
        }

        isLoading = false
    }

    func changeFeedType(to newType: FeedType) async {
        selectedFeedType = newType
        print("changing feedType to \(selectedFeedType)")
        await loadFeed()
    }

    func likePost(_ post: Post) async {
        do {
            try await apiService.likePost(postId: post.id)
            // Update local state if needed
        } catch {
            print("❌ Failed to like post: \(error)")
        }
    }

    func unlikePost(_ post: Post) async {
        do {
            try await apiService.unlikePost(postId: post.id)
            // Update local state if needed
        } catch {
            print("❌ Failed to unlike post: \(error)")
        }
    }
}

#Preview {
    FeedView()
        .environmentObject(AuthService.shared)
}
