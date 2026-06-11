import SwiftUI

struct CompetitionResultView: View {
    let competition: CompetitionWithEntries
    let entry: CompetitionEntry
    let onGoAgain: () -> Void
    let onEndRide: () -> Void
    @State private var updatedCompetition: CompetitionWithEntries?

    private var displayCompetition: CompetitionWithEntries { updatedCompetition ?? competition }

    private var myPosition: Int? {
        displayCompetition.myPosition
            ?? displayCompetition.entries.first(where: { $0.userId == entry.userId })?.globalRank
    }

    private var isLeader: Bool { myPosition == 1 }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    // Result card
                    VStack(spacing: 8) {
                        if isLeader {
                            Text("🏆 New Leader!")
                                .font(.headline)
                                .foregroundColor(AppColors.accentPrimary)
                        } else if let pos = myPosition {
                            Text("You ranked #\(pos)")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }

                        Text(SegmentWithRides.formatDuration(ms: entry.durationMs))
                            .font(.system(size: 64, weight: .black, design: .monospaced))
                            .foregroundColor(.black)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(Spacing.lg)
                    .background(
                        isLeader
                            ? AppColors.accentPrimary.opacity(0.1)
                            : AppColors.backgroundSecondary
                    )
                    .cornerRadius(Spacing.radiusLarge)
                    .overlay(
                        RoundedRectangle(cornerRadius: Spacing.radiusLarge)
                            .stroke(isLeader ? AppColors.accentPrimary : Color.clear, lineWidth: 1.5)
                    )
                    .padding(.horizontal, Spacing.lg)
                    .padding(.top, Spacing.lg)

                    // Updated leaderboard (top 5)
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("Leaderboard")
                            .font(.headline)
                            .padding(.horizontal, Spacing.lg)

                        ForEach(Array(displayCompetition.entries.prefix(5).enumerated()), id: \.offset) { _, e in
                            HStack(spacing: Spacing.md) {
                                Text(rankLabel(e.globalRank))
                                    .font(.system(size: 18))
                                    .frame(width: 28)
                                Text(e.displayName.isEmpty ? "Rider" : e.displayName)
                                    .fontWeight(e.userId == entry.userId ? .bold : .regular)
                                Spacer()
                                Text(SegmentWithRides.formatDuration(ms: e.durationMs))
                                    .font(.system(.body, design: .monospaced))
                                    .foregroundColor(e.userId == entry.userId ? AppColors.accentPrimary : .primary)
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, Spacing.cardPadding)
                            .background(
                                e.userId == entry.userId
                                    ? AppColors.accentPrimary.opacity(0.08)
                                    : AppColors.backgroundSecondary
                            )
                            .cornerRadius(12)
                            .padding(.horizontal, Spacing.lg)
                        }
                    }

                    // Actions
                    VStack(spacing: Spacing.sm) {
                        Button(action: onGoAgain) {
                            Label("Go Again", systemImage: "arrow.counterclockwise")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.black)
                                .foregroundColor(.white)
                                .cornerRadius(Spacing.radiusLarge)
                        }
                        Button(action: onEndRide) {
                            Text("End Ride & Save")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(AppColors.backgroundSecondary)
                                .cornerRadius(Spacing.radiusLarge)
                        }
                    }
                    .padding(.horizontal, Spacing.lg)
                    .padding(.bottom, Spacing.lg)
                }
            }
            .navigationTitle("Your Result")
            .navigationBarTitleDisplayMode(.inline)
            .task { await refreshLeaderboard() }
        }
    }

    private func rankLabel(_ rank: Int) -> String {
        switch rank {
        case 1: return "🥇"
        case 2: return "🥈"
        case 3: return "🥉"
        default: return "#\(rank)"
        }
    }

    private func refreshLeaderboard() async {
        updatedCompetition = try? await APIService.shared.fetchCompetition(id: competition.id)
    }
}
