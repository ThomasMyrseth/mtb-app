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
                
                SearchBarView(namespace: searchNamespace) {
                    withAnimation(.spring()) {
                        showingSearch = true
                    }
                }.padding(.horizontal)
                
                LazyVStack(spacing: 16) {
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
                            .padding(.horizontal)
                        }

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
                            .padding(.horizontal)
                        }
                    }

                    // Loading / empty states
                    if viewModel.isLoading {
                        ProgressView("Loading posts...")
                            .padding()
                    } else if viewModel.posts.isEmpty {
                        EmptyFeedView()
                            .padding()
                    }
                }
                .padding(.top)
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
            VStack(spacing: 20) {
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
                    .padding(.horizontal)
                
                Button("Find Riders") {
                    // Navigate to friends/discover view
                }
                .buttonStyle(.borderedProminent)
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

    private let apiService = APIService.shared

    func loadFeed() async {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        do {
            let res = try await apiService.fetchFeed(policy: .cached)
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
            let res = try await apiService.fetchFeed(policy: .force)
            self.posts = res.posts
            self.myLatestPost = res.myLatestPost
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Failed to refresh feed: \(error)")
        }

        isLoading = false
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
