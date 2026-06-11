//
//  LeaderBoardTrailView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 15/11/2025.
//
import SwiftUI
import MapKit

struct LeaderBoardTrailView: View {
    let trailId: String
    let trailName: String
    
    @State private var trailInfo: LeaderboardTrailInfo?
    @State private var isLoading = false
    @State private var errorMessage: String?

    @MainActor
    private func fetchLeaderboard() async {

        do {
            trailInfo = try await APIService.shared.fetchTrailLeaderboardInfo(trailId: trailId, limit: 100)
        } catch {
            errorMessage = error.localizedDescription
            print("Error: \(error)")
        }

        isLoading = false
    }
    
    @MainActor
    private func forceRefresh() async -> Void {
        isLoading = true
        errorMessage = nil
        trailInfo = nil
        
        do {
            trailInfo = try await APIService.shared.fetchTrailLeaderboardInfo(trailId: trailId, limit: 100, policy: .force)
        } catch {
            errorMessage = error.localizedDescription
            print("Error: \(error)")
        }

        isLoading = false
    }
    
    var body: some View {
        VStack {
            if isLoading {
                ProgressView("Loading leaderboard...")
            } else if let errorMessage = errorMessage {
                Text("Error: \(errorMessage)")
                    .foregroundColor(.red)
            } else if let trailInfo = trailInfo {
                LoadedLeaderBoardTrailView(trailInfo: trailInfo, forceRefresh: forceRefresh)
            }
        }
        .task(id: trailId) {
            await fetchLeaderboard()
        }
    }
}

private struct LoadedLeaderBoardTrailView: View {
    let trailInfo: LeaderboardTrailInfo
    let forceRefresh: () async -> Void
    @EnvironmentObject var authService: AuthService
    @Environment(\.colorScheme) var colorScheme

    @State private var showUserProfile = false
    @State private var selectedUser: User?
    @State private var fastestPost: Post?
    @State private var myRidePost: Post?
    @State private var fullScreenMap = false

    init(
        trailInfo: LeaderboardTrailInfo,
        forceRefresh: @escaping () async -> Void
    ) {
        self.trailInfo = trailInfo
        print("trailinfo: \(trailInfo)")
        _fastestPost = State(
            initialValue: trailInfo.rides.first { $0.id == trailInfo.bestTimeRideId }
        )
        _myRidePost = State(
            initialValue: trailInfo.myRide
        )
        self.forceRefresh = forceRefresh
    }

    private var trailLength: Double {
        let coords = trailInfo.trail.locationCoordinates
        guard coords.count >= 2 else { return 0 }
        var totalDistance: Double = 0
        for i in 1..<coords.count {
            let loc1 = CLLocation(latitude: coords[i-1].latitude, longitude: coords[i-1].longitude)
            let loc2 = CLLocation(latitude: coords[i].latitude, longitude: coords[i].longitude)
            totalDistance += loc1.distance(from: loc2)
        }
        return totalDistance
    }

    private var formattedLength: String {
        let systemStr = UserDefaults.standard.string(forKey: "unitSystem") ?? UnitSystem.metric.rawValue
        let system = UnitSystem(rawValue: systemStr) ?? .metric
        return UnitConverter.formatDistance(trailLength, system: system)
    }

    private func difficultyColor(for difficulty: TrailDifficulty) -> Color {
        switch difficulty {
        case .easy: return .green
        case .intermediate: return .yellow
        case .hard: return .red
        case .extreme: return Color(hex: "#360B00")
        case .unknown: return .gray
        }
    }

    private func styleIcon(for style: TrailStyle) -> String {
        switch style {
        case .downhill: return "arrow.down.right"
        case .crossCountry: return "figure.outdoor.cycle"
        case .enduro: return "mountain.2"
        case .freeride: return "wind"
        case .trail: return "point.topright.arrow.triangle.backward.to.point.bottomleft.scurvepath"
        case .unknown: return "questionmark"
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // MARK: - Header Section (Popup Style)
                VStack(alignment: .leading, spacing: 20) {
                    // Trail Name
                    Text(trailInfo.trail.name)
                        .font(.title)
                        .fontWeight(.bold)
                        .padding(.horizontal)
                        .frame(maxWidth: .infinity, alignment: .center)

                    // Badges Row
                    HStack(spacing: 12) {
                        // Difficulty Badge
                        HStack(spacing: 6) {
                            Circle()
                                .fill(difficultyColor(for: trailInfo.trail.displayValue))
                                .frame(width: 10, height: 10)
                            Text(trailInfo.trail.displayValue.displayName)
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(difficultyColor(for: trailInfo.trail.displayValue).opacity(0.15))
                        .foregroundColor(difficultyColor(for: trailInfo.trail.displayValue))
                        .cornerRadius(20)

                        // Style Badge
                        HStack(spacing: 6) {
                            Image(systemName: styleIcon(for: trailInfo.trail.styleType))
                                .font(.caption)
                            Text(trailInfo.trail.styleType.displayName)
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppColors.accentPrimary.opacity(0.15))
                        .foregroundColor(AppColors.accentPrimary)
                        .cornerRadius(20)
                    }
                    .padding(.horizontal)
                    .frame(maxWidth: .infinity, alignment: .center)

                    //MEDIA
                    if let imageUrls = trailInfo.trail.imageUrls, !imageUrls.isEmpty {
                        ImageCarouselView(imageUrls: imageUrls)
                            .frame(height: 300)
                    }
                    
                    
                    // Stats Cards
                    VStack(spacing: 16) {
                        LeaderboardTrailStatCard(
                            icon: "stopwatch.fill",
                            title: "Best Time",
                            value: UnitConverter.formatTimeFromMilliseconds(milliseconds: TimeInterval(trailInfo.bestTimeMs ?? 0)),
                            color: AppColors.accentPrimary,
                            isXl: true
                        )
                        HStack(spacing: 12) {
                            LeaderboardTrailStatCard(
                                icon: "ruler",
                                title: "Length",
                                value: formattedLength,
                                color: AppColors.iconClock
                            )
                            LeaderboardTrailStatCard(
                                icon: "person.2.fill",
                                title: "Riders",
                                value: "\(trailInfo.trail.riddenBy.count)",
                                color: .purple
                            )
                            LeaderboardTrailStatCard(
                                icon: "bicycle",
                                title: "Rides",
                                value: "\(trailInfo.trail.rideCount)",
                                color: AppColors.iconLocation
                            )
                        }
                    }
                    .padding(.horizontal)
                    
                    //my position
                    if let myPosition = trailInfo.myPosition {
                        LeaderboardTrailStatCard(icon: "medal.fill", title: "Your position", value: "\(myPosition)", color: AppColors.medal1st).padding(.horizontal)
                    }
                    
                    //slider values
                    VStack(alignment: .leading, spacing: 12) {
                        MetricSliderRow(title: "Difficulty", value: trailInfo.trail.averageDifficulty ?? 0.0, icon: "flag.fill")

                        MetricSliderRow(title: "Flowiness", value: trailInfo.trail.averageFlowiness ?? 0.0, icon: "water.waves")
                        MetricSliderRow(title: "Roughness", value: trailInfo.trail.averageRoughness ?? 0.0, icon: "mountain.2.fill")
                        MetricSliderRow(title: "Speedyness", value: trailInfo.trail.averageSpeedyness ?? 0.0, icon: "bolt.fill")
                        MetricSliderRow(title: "Crowdiness", value: trailInfo.trail.averageCrowdiness ?? 0.0, icon: "person.3.fill")
                        
                        if let hasJumps = trailInfo.trail.hasJumps, hasJumps {
                            HStack {
                                Image(systemName: "arrow.up.right.circle.fill")
                                    .foregroundColor(.orange)
                                Text("Features Jumps")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding()
                    .background(AppColors.backgroundSecondary)
                    .cornerRadius(Spacing.radiusLarge)
                    .shadow(color: .black.opacity(Spacing.shadowOpacity), radius: Spacing.shadowRadius, x: 0, y: Spacing.shadowY)
                    .padding(.horizontal)


                    // Description
                    if !trailInfo.trail.description.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("About")
                                .font(.headline)
                            Text(trailInfo.trail.description)
                                .font(.body)
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppColors.backgroundSecondary)
                        .cornerRadius(Spacing.radiusLarge)
                        .shadow(color: .black.opacity(Spacing.shadowOpacity), radius: Spacing.shadowRadius, x: 0, y: Spacing.shadowY)
                        .padding(.horizontal)
                    }
                }
                .padding(.top)

                // MARK: - Trail Map Section
                VStack(alignment: .leading, spacing: 8) {
                    Text("Trail Map")
                        .font(.headline)
                        .padding(.horizontal)

                    TrailMapView(trail: trailInfo.trail)
                        .frame(height: 250)
                        .cornerRadius(12)
                        .padding(.horizontal)
                        .shadow(radius: 2)
                }

                // MARK: - My Run Section
                if myRidePost != nil, let currentUser = authService.currentUser {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: Spacing.xs) {
                            Image(systemName: "chart.xyaxis.line")
                                .font(.caption)
                                .foregroundColor(.black)
                            Text("Your Run")
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(.black)
                        }
                        .padding(.vertical, Spacing.xs)
                        .padding(.horizontal, Spacing.md)
                        .background(AppColors.accentPrimary)
                        .clipShape(Capsule())
                        .frame(maxWidth: .infinity, alignment: .center)

                        FeedCardView(
                            post: Binding(
                                get: { myRidePost! },
                                set: { myRidePost = $0 }
                            ),
                            currentUser: currentUser,
                            onUserTap: { user in
                                selectedUser = user
                                showUserProfile = true
                            }
                        )
                    }
                    .padding(.vertical, Spacing.md)
                    .background(AppColors.backgroundSecondary)
                    .cornerRadius(Spacing.radiusLarge)
                    .padding(.horizontal)
                }

                // MARK: - Best Run Section
                if fastestPost != nil, let currentUser = authService.currentUser {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: Spacing.xs) {
                            Image(systemName: "crown.fill")
                                .font(.caption)
                                .foregroundColor(.black)
                            Text("Best Run")
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(.black)
                        }
                        .padding(.vertical, Spacing.xs)
                        .padding(.horizontal, Spacing.md)
                        .background(Color(hex: "FFD700"))
                        .clipShape(Capsule())
                        .frame(maxWidth: .infinity, alignment: .center)

                        FeedCardView(
                            post: Binding(
                                get: { fastestPost! },
                                set: { fastestPost = $0 }
                            ),
                            currentUser: currentUser,
                            onUserTap: { user in
                                selectedUser = user
                                showUserProfile = true
                            }
                        )
                    }
                    .padding(.vertical, Spacing.md)
                    .background(AppColors.backgroundSecondary)
                    .cornerRadius(Spacing.radiusLarge)
                    .padding(.horizontal)
                } else if trailInfo.rides.isEmpty {
                    // No rides yet - Be the first!
                    BeTheFirstCard(trailInfo: trailInfo)
                }

                Spacer(minLength: 20)
            }
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $showUserProfile) {
            if let user = selectedUser {
                UserProfileView(user: user)
            }
        }
        .refreshable {
            await forceRefresh()
        }
    }
}

// MARK: - Trail Stat Card
private struct LeaderboardTrailStatCard: View {
    let icon: String
    let title: String
    let value: String
    var color: Color = AppColors.accentPrimary
    var isXl: Bool = false

    var body: some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: icon)
                .font(isXl ? .title : .title2)
                .foregroundColor(isXl ? .white : color)
                .frame(width: isXl ? 56 : 44, height: isXl ? 56 : 44)
                .background(isXl ? .white.opacity(0.25) : color.opacity(0.15))
                .clipShape(Circle())

            Text(value)
                .font(isXl ? .largeTitle : .headline)
                .fontWeight(.bold)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundColor(isXl ? .white : .primary)

            Text(title)
                .font(.caption)
                .foregroundColor(isXl ? .white.opacity(0.75) : .secondary)
                .fontWeight(isXl ? .semibold : .regular)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, isXl ? Spacing.xl : Spacing.lg)
        .background(
            isXl
                ? AnyView(LinearGradient(
                    colors: [color.opacity(0.85), color.opacity(0.4)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                : AnyView(color.opacity(0.08))
        )
        .cornerRadius(Spacing.radiusLarge)
        .shadow(
            color: isXl ? color.opacity(0.4) : .black.opacity(Spacing.shadowOpacity),
            radius: isXl ? 16 : Spacing.shadowRadius,
            x: 0,
            y: isXl ? 6 : Spacing.shadowY
        )
    }
}

// MARK: - Be The First Card
private struct BeTheFirstCard: View {
    let trailInfo: LeaderboardTrailInfo
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            VStack(spacing: 12) {
                Image(systemName: "flag.checkered")
                    .font(.system(size: 50))
                    .foregroundColor(AppColors.accentPrimary)

                Text("Be the First!")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("No one has ridden this trail yet. Be the first to set a time and claim the record!")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical)

            // Call to Action
            VStack(spacing: 8) {
                HStack(spacing: 12) {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                    Text("Record a ride on this trail to become the first!")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(AppColors.accentPrimary.opacity(0.1))
                .cornerRadius(10)
            }
            .padding(.horizontal)
        }
        .padding(.vertical, Spacing.xl)
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusLarge)
        .shadow(color: .black.opacity(Spacing.shadowOpacity), radius: Spacing.shadowRadius, x: 0, y: Spacing.shadowY)
        .padding(.horizontal)
    }

    private func difficultyColor(for difficulty: TrailDifficulty) -> Color {
        switch difficulty {
        case .easy: return .green
        case .intermediate: return .yellow
        case .hard: return .red
        case .extreme: return .black
        case .unknown: return .gray
        }
    }
}
