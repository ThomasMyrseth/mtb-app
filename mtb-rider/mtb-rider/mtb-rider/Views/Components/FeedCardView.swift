import SwiftUI
import AVKit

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
        
        
        return VStack(alignment: .leading, spacing: Spacing.sm) {
            // User Header
            UserHeaderView(user: post.user, onTap: onUserTap)

            Text("\(daysSinceCreatedAt) days ago")
                .font(Font.caption2)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, Spacing.lg)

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
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.xs)

            // Ride Stats
            RideStatsView(ride: post.ride)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.xs)

            // Trail Info
            if !post.trails.isEmpty {
                TrailInfoView(trails: post.trails)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, Spacing.lg)
                    .padding(.vertical, Spacing.xs)
            }

            // Description
            if let description = post.ride.description, !description.isEmpty {
                Text(description)
                    .font(.body)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, Spacing.lg)
                    .padding(.vertical, Spacing.xs)
            }
            
            //map
            ZStack(alignment: .topTrailing) {
                FeedMapView(rideData: post.rideData)
                    .frame(height: fullScreenMap ? 500 : 250)
                    .cornerRadius(Spacing.radiusMedium)

                //allow users to view the map in fullscreen
                Button(action: {
                    self.fullScreenMap = !self.fullScreenMap
                }) {
                    Image(systemName: fullScreenMap ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        .padding(Spacing.sm)
                        .background(Color.black.opacity(0.6))
                        .foregroundColor(.white)
                        .cornerRadius(Spacing.radiusSmall)
                }
                .padding(Spacing.sm)
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.xs)

            //graphs
            RideChart(rideData: post.rideData)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.xs)
            
            // Content Section
            VStack(alignment: .leading, spacing: Spacing.md) {
                // Action Buttons
                ActionButtonsView(
                    isLiked: $isLiked,
                    onLike: { likePost() },
                    onComment: { self.showComments = !self.showComments}, //toggle
                    likeCount: likeCount
                )
                .padding(.horizontal, Spacing.lg)
                .padding(.top, Spacing.sm)

                if (showComments) { //user has to press the comment icon to see and engange
                    CommentsView(post: $post, currentUser: currentUser)
                        .padding(.horizontal, Spacing.lg)
                }
            }
            .padding(.bottom, Spacing.sm)
        }
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusMedium)
        .shadow(
            color: .black.opacity(Spacing.shadowOpacity),
            radius: Spacing.shadowRadius,
            x: 0,
            y: Spacing.shadowY
        )
        .overlay(
            RoundedRectangle(cornerRadius: Spacing.radiusMedium)
                .stroke(AppColors.accentPrimary.opacity(0.15), lineWidth: 1)
        )
        .padding(Spacing.md)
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
                            .fill(AppColors.accentPrimary.gradient)
                            .overlay {
                                Text(user.initials)
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.black) // Black text for contrast on Neon Green
                            }
                    }
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(user.fullName)
                                .font(.headline)
                                .foregroundColor(.primary)
                        }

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
                        
                        //streak and badges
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
                    }

                    Spacer()
                }
            }
            .buttonStyle(.plain)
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
            ForEach(Array(imageUrls.enumerated()), id: \.offset) { index, urlString in
                Group {
                    if isVideoURL(urlString), let url = URL(string: urlString) {
                        AutoplayVideoView(url: url, isActive: currentIndex == index)
                    } else {
                        AsyncImage(url: URL(string: urlString)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Rectangle()
                                .fill(Color.gray.opacity(0.3))
                                .overlay { ProgressView() }
                        }
                    }
                }
                .clipped()
                .tag(index)
            }
        }
        .tabViewStyle(PageTabViewStyle(indexDisplayMode: imageUrls.count > 1 ? .always : .never))
    }

    private func isVideoURL(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString) else { return false }
        return ["mov", "mp4", "m4v"].contains(url.pathExtension.lowercased())
    }
}

struct AutoplayVideoView: View {
    let url: URL
    let isActive: Bool
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    @State private var isMuted = true

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if let player {
                VideoPlayerLayerView(player: player)
            } else {
                Rectangle()
                    .fill(Color.black)
                    .overlay { ProgressView().tint(.white) }
            }

            Button {
                isMuted.toggle()
                player?.isMuted = isMuted
            } label: {
                Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.fill")
                    .font(.caption)
                    .foregroundColor(.white)
                    .padding(6)
                    .background(Color.black.opacity(0.6))
                    .clipShape(Circle())
            }
            .padding(8)
        }
        .onAppear { setupPlayer() }
        .onChange(of: isActive) { _, active in
            if active {
                player?.seek(to: .zero)
                player?.play()
            } else {
                player?.pause()
            }
        }
        .onDisappear {
            player?.pause()
            looper = nil
            player = nil
        }
    }

    private func setupPlayer() {
        let item = AVPlayerItem(url: url)
        let queuePlayer = AVQueuePlayer(playerItem: item)
        looper = AVPlayerLooper(player: queuePlayer, templateItem: item)
        queuePlayer.isMuted = isMuted
        player = queuePlayer
        if isActive { queuePlayer.play() }
    }
}

struct VideoPlayerLayerView: UIViewRepresentable {
    let player: AVQueuePlayer

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.player = player
        return view
    }

    func updateUIView(_ uiView: PlayerUIView, context: Context) {
        uiView.player = player
    }

    class PlayerUIView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }

        private var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

        var player: AVQueuePlayer? {
            get { playerLayer.player as? AVQueuePlayer }
            set {
                playerLayer.player = newValue
                playerLayer.videoGravity = .resizeAspectFill
            }
        }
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
                        .foregroundColor(isLiked ? AppColors.neonPink : .primary)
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
            .multilineTextAlignment(.center)
    }
}

struct RideStatsView: View {
    let ride: Ride

    var body: some View {
        VStack(spacing: 12) {
            if ride.isBikeparkMode == true {
                // Bikepark Mode Stats
                HStack(spacing: 20) {
                    StatView(icon: "arrow.triangle.2.circlepath", label: "Laps", value: "\(ride.laps ?? 1)")
                    StatView(icon: "arrow.down.right.circle.fill", label: "Ridetime", value: RideService.shared.formatTime(ride.timeRidingDown ?? 0))
                    StatView(icon: "arrow.up.right.circle.fill", label: "Lifttime", value: RideService.shared.formatTime(ride.timeRidingUp ?? 0))
                }
                HStack(spacing: 20) {
                    StatView(icon: "location.fill", label: "Total Distance", value: ride.formattedDistance)
                    StatView(icon: "gauge.with.needle.fill", label: "Top Speed", value: ride.formattedTopSpeed)
                    if let stillTime = ride.stillTime {
                        StatView(icon: "hourglass", label: "Line time", value: RideService.shared.formatTime(stillTime))
                    }
                }
            } else {
                // Main Stats
                HStack(spacing: 20) {
                    StatView(icon: "location.fill", label: "Distance", value: ride.formattedDistance)
                    StatView(icon: "clock.fill", label: "Duration", value: ride.formattedDuration)
                }

                HStack(spacing: 20) {
                    // Show moving avg speed when available (excludes stops), else fall back to overall avg
                    if let movingSpeed = ride.formattedMovingSpeed {
                        StatView(icon: "speedometer", label: "Moving Avg", value: movingSpeed)
                    } else {
                        StatView(icon: "speedometer", label: "Avg Speed", value: ride.formattedAverageSpeed)
                    }
                    StatView(icon: "gauge.with.needle.fill", label: "Top Speed", value: ride.formattedTopSpeed)
                }
            }

            // Airtime row
            HStack(spacing: 20) {
                if let airtime = ride.formattedAirtime {
                    StatView(icon: "airplane.departure", label: "Airtime", value: airtime)
                }
                if let airtimePerKm = ride.formattedAirtimePerKm {
                    StatView(icon: "chart.line.uptrend.xyaxis", label: "Airtime/km", value: airtimePerKm)
                }
            }

            // Heart rate row
            if ride.formattedAverageHeartRate != nil || ride.formattedMaxHeartRate != nil {
                HStack(spacing: 20) {
                    if let avgHR = ride.formattedAverageHeartRate {
                        StatView(icon: "heart.fill", label: "Avg HR", value: avgHR)
                    }
                    if let maxHR = ride.formattedMaxHeartRate {
                        StatView(icon: "heart.circle.fill", label: "Max HR", value: maxHR)
                    }
                    if let zone = ride.hrZone {
                        HRZoneBadge(zone: zone.zone, label: zone.label)
                    }
                }
            }

            // Calories
            if let energy = ride.formattedActiveEnergy {
                HStack(spacing: 20) {
                    StatView(icon: "flame.fill", label: "Calories", value: energy)
                }
            }
            
            // Time Distribution Bar
            if let tDown = ride.timeRidingDown, let tUp = ride.timeRidingUp, let tStill = ride.stillTime, (tDown + tUp + tStill) > 0 {
                TimeDistributionBar(timeDown: tDown, timeUp: tUp, timeStill: tStill)
            }
        }
    }
}

struct TimeDistributionBar: View {
    let timeDown: Double
    let timeUp: Double
    let timeStill: Double
    
    var body: some View {
        let total = timeDown + timeUp + timeStill
        let pctDown = total > 0 ? timeDown / total : 0
        let pctUp = total > 0 ? timeUp / total : 0
        let pctStill = total > 0 ? timeStill / total : 0
        
        VStack(alignment: .leading, spacing: 5) {
            Text("Time Distribution")
                .font(.caption2)
                .foregroundColor(.secondary)
            
            GeometryReader { geo in
                HStack(spacing: 0) {
                    if pctUp > 0 {
                        Rectangle()
                            .fill(Color.orange)
                            .frame(width: geo.size.width * CGFloat(pctUp))
                    }
                    if pctDown > 0 {
                        Rectangle()
                            .fill(Color.green)
                            .frame(width: geo.size.width * CGFloat(pctDown))
                    }
                    if pctStill > 0 {
                        Rectangle()
                            .fill(Color.blue)
                            .frame(width: geo.size.width * CGFloat(pctStill))
                    }
                }
                .cornerRadius(4)
            }
            .frame(height: 8)
            
            HStack {
                Circle().fill(Color.orange).frame(width: 6, height: 6)
                Text("Up (\(Int(pctUp * 100))%)").font(.system(size: 10))
                Spacer()
                Circle().fill(Color.green).frame(width: 6, height: 6)
                Text("Down (\(Int(pctDown * 100))%)").font(.system(size: 10))
                Spacer()
                Circle().fill(Color.blue).frame(width: 6, height: 6)
                Text("Still (\(Int(pctStill * 100))%)").font(.system(size: 10))
            }
            .foregroundColor(.secondary)
        }
        .padding(.top, 4)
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
                .foregroundColor(iconColor)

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

    private var iconColor: Color {
        switch icon {
        case "location.fill":
            return AppColors.iconDistance  // Tan for distance
        case "clock.fill":
            return AppColors.iconClock  // Tan for time
        case "speedometer":
            return AppColors.iconSpeed  // Dark green for speed
        case "gauge.with.needle.fill":
            return .orange  // Orange for top speed
        case "airplane.departure":
            return .indigo
        case "heart.fill", "flame.fill":
            return .red
        case "arrow.triangle.2.circlepath":
            return AppColors.accentPrimary
        case "arrow.down.right.circle.fill":
            return .green
        case "arrow.up.right.circle.fill":
            return .orange
        case "hourglass":
            return .blue
        default:
            return AppColors.accentPrimary
        }
    }
}

struct HRZoneBadge: View {
    let zone: Int
    let label: String

    private var zoneColor: Color {
        switch zone {
        case 1: return .blue
        case 2: return .green
        case 3: return .yellow
        case 4: return .orange
        default: return .red
        }
    }

    var body: some View {
        VStack(spacing: 2) {
            Text("Z\(zone)")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(zoneColor)
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(zoneColor.opacity(0.12))
        .cornerRadius(6)
    }
}

struct TrailInfoView: View {
    let trails: [Trail]

    var body: some View {
        VStack(alignment: .center, spacing: 8) {
            Text("Trails")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)

            HStack(alignment: .center, spacing: 8) {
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
        NavigationLink(destination: LeaderBoardTrailView(trailId: trail.id.uuidString, trailName: trail.name)) {
            HStack(spacing: 6) {
                Circle()
                    .fill(difficultyColor)
                    .frame(width: 8, height: 8)

                Text(trail.name)
                    .font(.caption)
                    .lineLimit(1)
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .background(AppColors.backgroundTertiary)
            .cornerRadius(Spacing.radiusSmall)
        }
    }

    private var difficultyColor: Color {
        switch trail.displayValue {
        case .easy: return .green
        case .intermediate: return .yellow
        case .hard: return .red
        case .extreme: return .black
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

