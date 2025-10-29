import SwiftUI

struct FeedCardView: View {
    @Binding var post: Post
    let currentUser: User
    let onUserTap: (User) -> Void
    @State private var currentImageIndex = 0
    @State private var isLiked = false
    @State private var fullScreenMap = false
    @State private var likeCount: Int
    @State private var showComments :Bool = false

    init(post: Binding<Post>, currentUser: User, onUserTap: @escaping (User) -> Void) {
        self._post = post
        self.currentUser = currentUser
        self.onUserTap = onUserTap
        _likeCount = State(initialValue: post.wrappedValue.totalLikes)
    }

    var body: some View {
        let daysSinceCreatedAt = Int(floor(Date().timeIntervalSince(post.ride.startTime ?? Date()) / (60 * 60 * 24)))
        
        
        return VStack(alignment: .leading, spacing: 4) {
            // User Header
            UserHeaderView(user: post.user, onTap: onUserTap)
            
            Text("\(daysSinceCreatedAt) days ago")
                .font(Font.caption2)
            
            // Image Carousel
            if !post.ride.images.isEmpty {
                ImageCarouselView(
                    imageUrls: post.ride.images,
                    currentIndex: $currentImageIndex
                )
                .frame(height: 300)
            }
            
            // Ride Info
            RideInfoView(post: post)
                .padding(4)
            
            // Ride Stats
            RideStatsView(ride: post.ride)
                .padding(4)
            
            // Trail Info
            if !post.trails.isEmpty {
                TrailInfoView(trails: post.trails)
                    .padding(4)
            }
            
            // Description
            if let description = post.ride.description, !description.isEmpty {
                Text(description)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            //map
            ZStack(alignment: .topTrailing) {
                FeedMapView(rideData: post.rideData)
                    .frame(height: fullScreenMap ? 500 : 250)
                    .cornerRadius(12)
                
                //allow users to view the map in fullscreen
                Button(action: {
                    self.fullScreenMap = !self.fullScreenMap
                }) {
                    Image(systemName: fullScreenMap ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        .padding(8)
                        .background(Color.black.opacity(0.6))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .padding(8)
            }
            .padding(.horizontal, 16)
            
            //graphs
            RideChart(rideData: post.rideData)
            
            // Content Section
            VStack(alignment: .leading, spacing: 12) {
                // Action Buttons
                ActionButtonsView(
                    isLiked: $isLiked,
                    onLike: { likePost() },
                    onComment: { self.showComments = !self.showComments}, //toggle
                    likeCount: likeCount
                )
                if (showComments) { //user has to press the comment icon to see and engange
                    CommentsView(post: $post, currentUser: currentUser)
                }
            }
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 2)
        }
        .padding(12)
    }

    private func likePost() {
        // Optimistically update UI
        isLiked.toggle()
        likeCount += isLiked ? 1 : -1

        // Call API asynchronously
        Task {
            do {
                if isLiked {
                    try await APIService.shared.likePost(postId: post.id)
                } else {
                    try await APIService.shared.unlikePost(postId: post.id)
                }
            } catch {
                // If the API call fails, revert optimistic update
                isLiked.toggle()
                likeCount += isLiked ? 1 : -1
                print("❌ Failed to update like status: \(error)")
            }
        }
    }
}

struct UserHeaderView: View {
    let user: User
    let onTap: (User) -> Void

    var body: some View {
        HStack {
            Button(action: { onTap(user) }) {
                HStack {
                    AsyncImage(url: URL(string: user.profileImageUrl ?? "")) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle()
                            .fill(Color.blue.gradient)
                            .overlay {
                                Text(user.initials)
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                            }
                    }
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        Text(user.fullName)
                            .font(.headline)
                            .foregroundColor(.primary)

                        if let location = user.location {
                            HStack(spacing: 4) {
                                if let nationality = user.nationality, !nationality.isEmpty {
                                    Text(countryFlag(for: nationality))
                                        .font(.caption)
                                }
                                Text(location)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }

                    Spacer()
                }
            }
            .buttonStyle(.plain)

            Button(action: {}) {
                Image(systemName: "ellipsis")
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct ImageCarouselView: View {
    let imageUrls: [String]
    @Binding var currentIndex: Int

    var body: some View {
        TabView(selection: $currentIndex) {
            ForEach(Array(imageUrls.enumerated()), id: \.offset) { index, imageUrl in
                AsyncImage(url: URL(string: imageUrl)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .overlay {
                            ProgressView()
                        }
                }
                .clipped()
                .tag(index)
            }
        }
        .tabViewStyle(PageTabViewStyle(indexDisplayMode: imageUrls.count > 1 ? .always : .never))
    }
}

struct ActionButtonsView: View {
    @Binding var isLiked: Bool
    let onLike: () -> Void
    let onComment: () -> Void
    let likeCount: Int

    var body: some View {
        HStack(spacing: 16) {
            HStack(spacing: 2) {
                Button(action: onLike) {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .font(.title2)
                        .foregroundColor(isLiked ? .red : .primary)
                }
                Text("\(likeCount)")
                    .fontWeight(.semibold)
            }

            Button(action: onComment) {
                Image(systemName: "bubble.right")
                    .font(.title2)
                    .foregroundColor(.primary)
            }
        }
        .buttonStyle(.plain)
    }
}

struct RideInfoView: View {
    let post: Post

    var body: some View {
        Text(post.ride.title)
            .font(.headline)
            .fontWeight(.bold)
    }
}

struct RideStatsView: View {
    let ride: Ride

    var body: some View {
        HStack(spacing: 20) {
            StatView(
                icon: "location",
                label: "Distance",
                value: ride.formattedDistance
            )

            StatView(
                icon: "clock",
                label: "Duration",
                value: ride.formattedDuration
            )

            StatView(
                icon: "speedometer",
                label: "Avg Speed",
                value: ride.formattedAverageSpeed
            )

            Spacer()
        }
    }
}

struct StatView: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(.blue)

            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.caption)
                    .fontWeight(.semibold)

                Text(label)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct TrailInfoView: View {
    let trails: [Trail]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Trails")
                .font(.caption)
                .foregroundColor(.secondary)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 8) {
                ForEach(trails.prefix(4)) { trail in
                    TrailBadge(trail: trail)
                }
            }
        }
    }
}

struct TrailBadge: View {
    let trail: Trail

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(difficultyColor)
                .frame(width: 8, height: 8)

            Text(trail.name)
                .font(.caption)
                .lineLimit(1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(8)
    }

    private var difficultyColor: Color {
        switch trail.difficultyLevel {
        case .beginner: return .green
        case .intermediate: return .blue
        case .advanced: return .red
        case .expert: return .black
        case .unknown: return .gray
        }
    }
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

