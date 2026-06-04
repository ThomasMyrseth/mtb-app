import SwiftUI
import AVKit

struct FeedCardView: View {
    @Binding var post: Post
    let currentUser: User
    let onUserTap: (User) -> Void
    @State private var fullScreenMap = false
    @State private var showComments: Bool
    @State private var isExporting = false
    @State private var sharePreviewItem: IdentifiableImage? = nil
    @State private var showActionsMenu: Bool = false
    @State private var showCreateSegment: Bool = false

    init(post: Binding<Post>, currentUser: User, onUserTap: @escaping (User) -> Void) {
        self._post = post
        self.currentUser = currentUser
        self.onUserTap = onUserTap
        self.showComments = post.comments.isEmpty ? false : true
    }

    var body: some View {
        let daysSinceCreatedAt = Int(floor(Date().timeIntervalSince(post.ride.startTime ?? Date()) / (60 * 60 * 24)))
        
        
        return VStack(alignment: .leading, spacing: Spacing.sm) {
            // User Header
            UserHeaderView(user: post.user, onTap: onUserTap, onMenu: { showActionsMenu = true })

            Text("\(daysSinceCreatedAt) days ago")
                .font(Font.caption2)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, Spacing.lg)

            // Image Carousel
            if !post.ride.images.isEmpty {
                ImageCarouselView(
                    imageUrls: post.ride.images,
                )
                .padding(.horizontal, Spacing.lg)
            }

            // Ride Info
            RideInfoView(post: post)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.xs)

            // Bike pill
            if let bikeName = post.ride.bikeName, !bikeName.isEmpty {
                NavigationLink(destination: UserProfileView(user: post.user)) {
                    HStack(spacing: 4) {
                        Image(systemName: "bicycle")
                            .font(.caption2)
                        Text(bikeName)
                            .font(.caption)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, Spacing.sm)
                    .padding(.vertical, Spacing.xs)
                    .background(AppColors.accentPrimary.opacity(0.12))
                    .foregroundColor(AppColors.accentPrimary)
                    .cornerRadius(Spacing.radiusSmall)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, Spacing.lg)
            }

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

            // Segment Info
            if !post.segments.isEmpty {
                SegmentInfoView(segments: post.segments, rideId: post.ride.id)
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
                    post: post,
                    currentUserId: currentUser.id.uuidString,
                    onComment: { self.showComments = !self.showComments },
                    onShare: {
                        isExporting = true
                        Task {
                            let image = await renderShareCard(post: post)
                            isExporting = false
                            sharePreviewItem = IdentifiableImage(image: image)
                        }
                    }
                )
                .padding(.horizontal, Spacing.lg)
                .padding(.top, Spacing.sm)

                if (showComments) {
                    CommentsView(post: $post, currentUser: currentUser)
                        .padding(.horizontal, Spacing.lg)
                }
            }
            .padding(.bottom, Spacing.sm)
        }
        .overlay {
            if isExporting {
                RoundedRectangle(cornerRadius: Spacing.radiusMedium)
                    .fill(Color.black.opacity(0.4))
                    .overlay { ProgressView().tint(.white) }
            }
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
        .sheet(item: $sharePreviewItem) { item in
            SharePreviewSheet(image: item.image)
        }
        .sheet(isPresented: $showCreateSegment) {
            CreateSegmentView(post: post) { }
        }
        .confirmationDialog("Post Actions", isPresented: $showActionsMenu, titleVisibility: .hidden) {
            Button("Add Segment") { showCreateSegment = true }
            Button("Cancel", role: .cancel) { }
        }
    }
}

struct UserHeaderView: View {
    let user: User
    let onTap: (User) -> Void
    var onMenu: (() -> Void)? = nil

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

            if let onMenu {
                Button(action: onMenu) {
                    Image(systemName: "ellipsis")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .padding(8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}


struct ActionButtonsView: View {
    let post: Post
    let currentUserId: String
    let onComment: () -> Void
    let onShare: () -> Void

    @State private var isLiked: Bool
    @State private var likeCount: Int

    init(post: Post, currentUserId: String, onComment: @escaping () -> Void, onShare: @escaping () -> Void) {
        self.post = post
        self.currentUserId = currentUserId
        self.onComment = onComment
        self.onShare = onShare
        _isLiked = State(initialValue: post.isLikedBy(userId: currentUserId))
        _likeCount = State(initialValue: post.totalLikes)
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

    var body: some View {
        HStack(spacing: 16) {
            HStack(spacing: 2) {
                Button(action: likePost) {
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

            Spacer()

            Button(action: onShare) {
                Image(systemName: "square.and.arrow.up")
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
                if ride.isBikeparkMode == true {
                    HStack(spacing: 20) {
                        StatView(icon: "arrow.triangle.2.circlepath", label: "Laps", value: "\(ride.laps ?? 1)")
                        StatView(icon: "arrow.down.right.circle.fill", label: "Ridetime", value: RideService.shared.formatTime(ride.timeRidingDown ?? 0))
                        StatView(icon: "arrow.up.right.circle.fill", label: "Lifttime", value: RideService.shared.formatTime(ride.timeRidingUp ?? 0))
                    }
                }
                HStack(spacing: 20) {
                    StatView(icon: "location.fill", label: "Total Distance", value: ride.formattedDistance)
                    StatView(icon: "gauge.with.needle.fill", label: "Top Speed", value: ride.formattedTopSpeed)
                    if let stillTime = ride.stillTime {
                        StatView(icon: "hourglass", label: ride.isBikeparkMode == true ? "Line time" : "Still time", value: RideService.shared.formatTime(stillTime))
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
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(iconColor)
                .frame(width: 28, height: 28)
                .background(iconColor.opacity(0.15))
                .clipShape(Circle())

            Text(value)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.primary)

            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.sm)
        .padding(.horizontal, Spacing.xs)
        .background(iconColor.opacity(0.08))
        .cornerRadius(Spacing.radiusMedium)
    }

    private var iconColor: Color {
        switch icon {
        case "location.fill":               return AppColors.iconDistance   // neon pink
        case "clock.fill":                  return AppColors.iconClock      // neon cyan
        case "speedometer":                 return AppColors.iconSpeed      // neon green
        case "gauge.with.needle.fill":      return AppColors.iconLocation   // neon orange (top speed)
        case "airplane.departure":          return .indigo                  // airtime
        case "chart.line.uptrend.xyaxis":   return .teal                   // airtime/km
        case "heart.fill":                  return .red                     // avg HR
        case "heart.circle.fill":           return .pink                    // max HR
        case "flame.fill":                  return .orange                  // calories
        case "arrow.triangle.2.circlepath": return .purple                  // laps
        case "arrow.down.right.circle.fill": return .mint                   // ridetime down
        case "arrow.up.right.circle.fill":  return .yellow                  // lifttime up
        case "hourglass":                   return Color(hex: "8B5CF6")     // line time (violet)
        default:                            return AppColors.accentPrimary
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

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .center, spacing: 8) {
                    ForEach(trails.prefix(4)) { trail in
                        TrailBadge(trail: trail)
                    }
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
            .background(AppColors.backgroundPrimary)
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

struct SegmentInfoView: View {
    let segments: [SegmentWithRides]
    let rideId: String

    var body: some View {
        VStack(alignment: .center, spacing: 8) {
            Text("Segments")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .center, spacing: 8) {
                    ForEach(segments) { segment in
                        SegmentBadge(segment: segment, rideId: rideId)
                    }
                }
            }
        }
    }
}

struct SegmentBadge: View {
    let segment: SegmentWithRides
    let rideId: String

    private var rank: Int? { segment.userRank(for: rideId) }

    var body: some View {
        NavigationLink(destination: LeaderBoardSegmentView(
            segmentId: segment.id.uuidString,
            segmentName: segment.name
        )) {
            HStack(spacing: 6) {
                Image(systemName: "flag.checkered")
                    .font(.system(size: 8))
                    .foregroundColor(AppColors.accentPrimary)

                Text(segment.name)
                    .font(.caption)
                    .lineLimit(1)
                    .foregroundColor(.primary)

                if let rank {
                    Text("#\(rank)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(rank == 1 ? Color.yellow : AppColors.accentPrimary)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(rank == 1 ? Color.yellow.opacity(0.15) : AppColors.accentPrimary.opacity(0.15))
                        .cornerRadius(4)
                }
            }
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .background(AppColors.backgroundPrimary)
            .cornerRadius(Spacing.radiusSmall)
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

