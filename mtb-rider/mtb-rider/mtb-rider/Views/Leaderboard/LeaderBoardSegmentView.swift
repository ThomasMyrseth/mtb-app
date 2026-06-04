import SwiftUI

struct LeaderBoardSegmentView: View {
    let segmentId: String
    let segmentName: String

    @State private var segment: SegmentWithRides?
    @State private var isLoading: Bool = true
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let errorMessage {
                Text(errorMessage)
                    .foregroundColor(.secondary)
                    .padding()
            } else if let segment {
                LoadedSegmentLeaderboardView(segment: segment)
            }
        }
        .navigationTitle(segmentName)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async {
        isLoading = true
        errorMessage = nil
        do {
            segment = try await APIService.shared.fetchSegment(segmentId: segmentId, policy: .force)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

private struct LoadedSegmentLeaderboardView: View {
    let segment: SegmentWithRides
    @EnvironmentObject var authService: AuthService

    private var sortedRides: [SegmentRide] {
        segment.rides.sorted { $0.durationMs < $1.durationMs }
    }

    private var bestTime: String {
        guard let best = sortedRides.first else { return "--" }
        return SegmentWithRides.formatDuration(ms: best.durationMs)
    }

    private var myPosition: Int? {
        guard let userId = authService.currentUser?.id else { return nil }
        let myRides = sortedRides.filter { $0.userId == userId }
        guard let myBest = myRides.first else { return nil }
        return (sortedRides.firstIndex(where: { $0.id == myBest.id }) ?? 0) + 1
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // 1. Best Time XL stat card
                SegmentStatCard(icon: "stopwatch.fill", title: "Best Time",
                    value: bestTime, color: AppColors.accentPrimary, isXl: true)
                .padding(.horizontal)

                // 2. Riders + Runs grid
                HStack(spacing: 12) {
                    SegmentStatCard(icon: "person.2.fill", title: "Riders",
                        value: "\(segment.riddenBy.count)", color: .purple)
                    SegmentStatCard(icon: "flag.checkered", title: "Runs",
                        value: "\(sortedRides.count)", color: AppColors.iconLocation)
                }
                .padding(.horizontal)

                // 3. My Position (if user has ridden)
                if let pos = myPosition {
                    SegmentStatCard(icon: "medal.fill", title: "Your Position",
                        value: "#\(pos)", color: AppColors.medal1st, isXl: false)
                    .padding(.horizontal)
                }

                // 4. Segment map
                if let coords = segment.coordinates, !coords.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Segment Map")
                            .font(.headline)
                            .padding(.horizontal)
                        CoordinateMapView(coordinates: coords)
                            .frame(height: 220)
                            .cornerRadius(12)
                            .padding(.horizontal)
                            .shadow(radius: 2)
                    }
                }

                // 5. Parent trail link
                if let trailId = segment.trailId {
                    NavigationLink(destination: LeaderBoardTrailView(
                        trailId: trailId.uuidString,
                        trailName: ""
                    )) {
                        HStack(spacing: 8) {
                            Image(systemName: "map.fill")
                                .font(.subheadline)
                            Text("View Parent Trail")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.md)
                        .background(AppColors.accentPrimary.opacity(0.15))
                        .foregroundColor(AppColors.accentPrimary)
                        .cornerRadius(Spacing.radiusMedium)
                    }
                    .padding(.horizontal)
                }

                // 6. Leaderboard list
                if !sortedRides.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("Leaderboard")
                            .font(.headline)
                            .padding(.horizontal)

                        ForEach(Array(sortedRides.enumerated()), id: \.element.id) { index, ride in
                            SegmentLeaderboardRow(rank: index + 1, ride: ride)
                        }
                    }
                }

                Spacer(minLength: 20)
            }
            .padding(.top)
        }
        .background(Color(.systemGroupedBackground))
    }
}

// MARK: - Stat Card (duplicated from LeaderBoardTrailView which is private)
private struct SegmentStatCard: View {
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

// MARK: - Leaderboard Row
private struct SegmentLeaderboardRow: View {
    let rank: Int
    let ride: SegmentRide

    private var badgeColor: Color {
        switch rank {
        case 1: return AppColors.medal1st
        case 2: return AppColors.medal2nd
        case 3: return AppColors.medal3rd
        default: return Color.gray.opacity(0.3)
        }
    }

    var body: some View {
        HStack(spacing: Spacing.md) {
            ZStack {
                Circle()
                    .fill(badgeColor)
                    .frame(width: 40, height: 40)
                Text("\(rank)")
                    .font(rank <= 3 ? .headline : .subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(rank <= 3 ? .white : .secondary)
            }

            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(SegmentWithRides.formatDuration(ms: ride.durationMs))
                    .font(.headline)
                    .fontWeight(.bold)
                if let date = ride.createdAt {
                    Text(date.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()
        }
        .padding(Spacing.lg)
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusMedium)
        .shadow(radius: 1)
        .padding(.horizontal, Spacing.lg)
    }
}
