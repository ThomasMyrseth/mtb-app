import SwiftUI

struct CompetitionView: View {
    let competitionId: UUID
    @Environment(\.dismiss) private var dismiss
    @State private var competition: CompetitionWithEntries?
    @State private var segment: SegmentWithRides?
    @State private var isLoading = true
    @State private var showCountdown = false

    var body: some View {
        NavigationView {
            Group {
                if isLoading {
                    ProgressView("Loading...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let competition, let segment {
                    content(competition: competition, segment: segment)
                } else {
                    ContentUnavailableView("Competition not found", systemImage: "flag.slash")
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .foregroundColor(.primary)
                    }
                }
            }
            .task { await load() }
        }
        .fullScreenCover(isPresented: $showCountdown) {
            if let competition, let segment {
                CompetitionCountdownView(competition: competition, segment: segment)
            }
        }
    }

    private func content(competition: CompetitionWithEntries, segment: SegmentWithRides) -> some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                // QR Card preview (compact)
                CompetitionQRCardView(
                    competition: Competition(
                        id: competition.id,
                        createdAt: competition.createdAt,
                        segmentId: competition.segmentId,
                        createdBy: competition.createdBy,
                        name: competition.name,
                        description: competition.description,
                        startsAt: competition.startsAt,
                        endsAt: competition.endsAt
                    ),
                    segment: segment,
                    bestTimeMs: competition.bestTimeMs
                )
                .padding(.horizontal, Spacing.lg)
                .padding(.top, Spacing.lg)

                // Leaderboard
                if !competition.entries.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("Leaderboard")
                            .font(.headline)
                            .padding(.horizontal, Spacing.lg)

                        ForEach(Array(competition.entries.prefix(10).enumerated()), id: \.offset) { index, entry in
                            CompetitionLeaderboardEntryRow(entry: entry, rank: entry.globalRank)
                        }
                        .padding(.horizontal, Spacing.lg)
                    }
                }

                // Start button
                if competition.isActive {
                    Button(action: { showCountdown = true }) {
                        HStack {
                            Image(systemName: "bicycle")
                            Text("Start My Run")
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppColors.accentPrimary)
                        .foregroundColor(.white)
                        .cornerRadius(Spacing.radiusLarge)
                    }
                    .padding(.horizontal, Spacing.lg)
                    Text("Timer starts after a 10-second countdown")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else if competition.isExpired {
                    Label("Event has ended", systemImage: "flag.slash")
                        .foregroundColor(.secondary)
                        .padding()
                } else {
                    Label("Opens \(formattedDate(competition.startsAt))", systemImage: "calendar")
                        .foregroundColor(.secondary)
                        .padding()
                }

                Spacer(minLength: Spacing.lg)
            }
        }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        guard let comp = try? await APIService.shared.fetchCompetition(id: competitionId) else { return }
        competition = comp
        segment = try? await APIService.shared.fetchSegment(segmentId: comp.segmentId.uuidString)
    }

    private func formattedDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f.string(from: date)
    }
}

// MARK: - Leaderboard Entry Row

private struct CompetitionLeaderboardEntryRow: View {
    let entry: CompetitionLeaderboardEntry
    let rank: Int

    var body: some View {
        HStack(spacing: Spacing.md) {
            Text(rankLabel)
                .font(.system(size: 18))
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayName.isEmpty ? "Rider" : entry.displayName)
                    .fontWeight(.semibold)
            }
            Spacer()
            Text(SegmentWithRides.formatDuration(ms: entry.durationMs))
                .fontWeight(.bold)
                .foregroundColor(rank == 1 ? AppColors.accentPrimary : .primary)
                .font(.system(.body, design: .monospaced))
        }
        .padding(.vertical, 6)
        .padding(.horizontal, Spacing.cardPadding)
        .background(AppColors.backgroundSecondary)
        .cornerRadius(12)
    }

    private var rankLabel: String {
        switch rank {
        case 1: return "🥇"
        case 2: return "🥈"
        case 3: return "🥉"
        default: return "#\(rank)"
        }
    }
}
