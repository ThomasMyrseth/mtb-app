import SwiftUI

struct LeaderboardView: View {
    @State private var selectedTimeframe: LeaderboardTimeframe = .week
    @State private var leaderboard: [LeaderboardEntry] = []
    @State private var isLoading = false

    var body: some View {
        NavigationView {
            VStack {
                // Timeframe Selector
                Picker("Timeframe", selection: $selectedTimeframe) {
                    ForEach(LeaderboardTimeframe.allCases, id: \.self) { timeframe in
                        Text(timeframe.displayName).tag(timeframe)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()

                // Leaderboard List
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if leaderboard.isEmpty {
                    EmptyLeaderboardView()
                } else {
                    List {
                        ForEach(Array(leaderboard.enumerated()), id: \.1.id) { index, entry in
                            LeaderboardRowView(
                                entry: entry,
                                position: index + 1
                            )
                        }
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Leaderboard")
            .onChange(of: selectedTimeframe) { _, _ in
                loadLeaderboard()
            }
            .onAppear {
                loadLeaderboard()
            }
        }
    }

    private func loadLeaderboard() {
        isLoading = true
        // Placeholder implementation
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            isLoading = false
            // Add sample data
            leaderboard = []
        }
    }
}

struct LeaderboardRowView: View {
    let entry: LeaderboardEntry
    let position: Int

    var body: some View {
        HStack {
            // Position
            ZStack {
                Circle()
                    .fill(positionColor)
                    .frame(width: 30, height: 30)

                Text("\(position)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }

            // User Info
            HStack {
                AsyncImage(url: URL(string: entry.user.profileImageUrl ?? "")) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle()
                        .fill(Color.blue.gradient)
                        .overlay {
                            Text(entry.user.initials)
                                .foregroundColor(.white)
                                .fontWeight(.semibold)
                        }
                }
                .frame(width: 40, height: 40)
                .clipShape(Circle())

                VStack(alignment: .leading) {
                    Text(entry.user.fullName)
                        .font(.headline)

                    Text("\(entry.totalRides) rides")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Distance
            VStack(alignment: .trailing) {
                Text(String(format: "%.1f km", entry.totalDistance / 1000))
                    .font(.headline)
                    .foregroundColor(.blue)

                Text("distance")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 8)
    }

    private var positionColor: Color {
        switch position {
        case 1: return .yellow
        case 2: return .gray
        case 3: return Color.orange
        default: return .blue
        }
    }
}

struct EmptyLeaderboardView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "chart.bar")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No data available")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Complete some rides to see the leaderboard!")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

#Preview {
    LeaderboardView()
}