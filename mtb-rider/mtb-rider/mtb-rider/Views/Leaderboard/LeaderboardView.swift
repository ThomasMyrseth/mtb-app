import SwiftUI

struct LeaderboardView: View {
    @State private var selectedTrailId: String?
    @State private var leaderboard: Leaderboard?
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if let trailId = selectedTrailId {
                // Show leaderboard for selected trail
                Group {
                    if isLoading {
                        ProgressView("Loading leaderboard...")
                    } else if let errorMessage = errorMessage {
                        ErrorView(message: errorMessage) {
                            Task {
                                await fetchLeaderboard(for: trailId)
                            }
                        }
                    } else if let leaderboard = leaderboard {
                        LeaderboardContentView(leaderboard: leaderboard)
                    } else {
                        Text("No data available")
                    }
                }
                .navigationTitle("Leaderboard")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Change Trail") {
                            selectedTrailId = nil
                            leaderboard = nil
                            errorMessage = nil
                        }
                    }
                }
            } else {
                // Show trail search
                TrailSearchView(selectedTrailId: $selectedTrailId)
                    .navigationTitle("Select Trail")
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .onChange(of: selectedTrailId) { newValue, _ in
            if let trailId = newValue {
                Task {
                    await fetchLeaderboard(for: trailId)
                }
            }
        }
    }

    private func fetchLeaderboard(for trailId: String) async {
        // Check if we have cached data for this specific trail
        let hasCachedData = Cache.shared.leaderboards?.first(where: { $0.trail.id.uuidString == trailId }) != nil

        // Only show loading if we don't have cached data
        if !hasCachedData {
            isLoading = true
        }
        errorMessage = nil

        do {
            leaderboard = try await APIService.shared.getLeaderBoardFor(trailId: trailId, limit: 30)
        } catch {
            errorMessage = "Failed to load leaderboard: \(error.localizedDescription)"
        }

        isLoading = false
    }
}

// MARK: - Content View
struct LeaderboardContentView: View {
    let leaderboard: Leaderboard

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Trail Header
                TrailHeaderCard(trail: leaderboard.trail)

                // User's Position (if they have one)
                if let myEntry = leaderboard.myEntry, let myPosition = leaderboard.myPosition {
                    MyPositionCard(entry: myEntry, position: myPosition)
                }

                // Top Entries
                VStack(alignment: .leading, spacing: 12) {
                    Text("Top Riders")
                        .font(.headline)
                        .padding(.horizontal)

                    ForEach(Array(leaderboard.topEntries.enumerated()), id: \.element.id) { index, post in
                        LeaderboardEntryRow(
                            position: index + 1,
                            post: post
                        )
                    }
                }
            }
            .padding(.vertical)
        }
    }
}

// MARK: - Trail Header Card
struct TrailHeaderCard: View {
    let trail: Trail

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(trail.name)
                .font(.title2)
                .fontWeight(.bold)

            Text(trail.description)
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack {
                Label(trail.difficultyLevel.displayName, systemImage: "chart.bar.fill")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(difficultyColor(for: trail.difficultyLevel).opacity(0.2))
                    .foregroundColor(difficultyColor(for: trail.difficultyLevel))
                    .cornerRadius(8)

                Label(trail.styleType.displayName, systemImage: "bicycle")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.blue.opacity(0.2))
                    .foregroundColor(.blue)
                    .cornerRadius(8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
        .padding(.horizontal)
    }

    private func difficultyColor(for difficulty: TrailDifficulty) -> Color {
        switch difficulty {
        case .beginner: return .green
        case .intermediate: return .blue
        case .advanced: return .orange
        case .expert: return .red
        case .unknown: return .gray
        }
    }
}

// MARK: - My Position Card
struct MyPositionCard: View {
    let entry: Post
    let position: Int

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Your Best Time")
                    .font(.headline)
                Spacer()
                Text("#\(position)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
            }

            HStack(spacing: 16) {
                // Profile image
                if let imageUrl = entry.user.profileImageUrl, let url = URL(string: imageUrl) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Circle()
                            .fill(Color.gray.opacity(0.3))
                    }
                    .frame(width: 50, height: 50)
                    .clipShape(Circle())
                } else {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 50, height: 50)
                        .overlay(
                            Text(entry.user.initials)
                                .font(.headline)
                                .foregroundColor(.white)
                        )
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.user.fullName)
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    Text(formatDuration(entry.ride.totalDuration))
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(entry.ride.formattedDistance)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    if let topSpeed = entry.ride.topSpeed, topSpeed > 0 {
                        Text(String(format: "%.1f km/h", topSpeed * 3.6))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.blue, lineWidth: 2)
        )
        .padding(.horizontal)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        let seconds = Int(duration) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}

// MARK: - Leaderboard Entry Row
struct LeaderboardEntryRow: View {
    let position: Int
    let post: Post

    var body: some View {
        HStack(spacing: 12) {
            // Position badge
            ZStack {
                if position <= 3 {
                    Circle()
                        .fill(medalColor(for: position))
                        .frame(width: 40, height: 40)
                    Text("\(position)")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                } else {
                    Circle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(width: 40, height: 40)
                    Text("\(position)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                }
            }

            // Profile image
            if let imageUrl = post.user.profileImageUrl, let url = URL(string: imageUrl) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                }
                .frame(width: 45, height: 45)
                .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 45, height: 45)
                    .overlay(
                        Text(post.user.initials)
                            .font(.subheadline)
                            .foregroundColor(.white)
                    )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(post.user.fullName)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                if let location = post.user.location {
                    Text(location)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(formatDuration(post.ride.totalDuration))
                    .font(.headline)
                    .fontWeight(.bold)

                Text(post.ride.formattedDistance)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 1)
        .padding(.horizontal)
    }

    private func medalColor(for position: Int) -> Color {
        switch position {
        case 1: return Color.yellow
        case 2: return Color.gray
        case 3: return Color.orange
        default: return Color.gray.opacity(0.3)
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        let seconds = Int(duration) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}

// MARK: - Error View
struct ErrorView: View {
    let message: String
    let retryAction: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 50))
                .foregroundColor(.orange)

            Text("Error")
                .font(.headline)

            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button(action: retryAction) {
                Text("Retry")
                    .fontWeight(.semibold)
                    .frame(minWidth: 120)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
        }
        .padding()
    }
}

// MARK: - Trail Search View
struct TrailSearchView: View {
    @Binding var selectedTrailId: String?
    @State private var searchText = ""
    @State private var trailsIHaveRidden: [LeaderboardTrail] = []
    @State private var allTrails: [LeaderboardTrail] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var filteredRiddenTrails: [LeaderboardTrail] {
        if searchText.isEmpty {
            return trailsIHaveRidden
        }
        return trailsIHaveRidden.filter { trail in
            trail.name.lowercased().contains(searchText.lowercased())
        }
    }

    var filteredAllTrails: [LeaderboardTrail] {
        if searchText.isEmpty {
            return allTrails
        }
        return allTrails.filter { trail in
            trail.name.lowercased().contains(searchText.lowercased())
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.gray)

                TextField("Search trails...", text: $searchText)
                    .textFieldStyle(PlainTextFieldStyle())

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                    }
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(10)
            .padding()

            if isLoading {
                ProgressView("Loading trails...")
                    .padding()
            } else if let errorMessage = errorMessage {
                VStack(spacing: 12) {
                    Text("Error loading trails")
                        .font(.headline)
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Button("Retry") {
                        Task {
                            await fetchTrails()
                        }
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
            } else {
                ScrollView {
                    VStack(alignment: .center, spacing: 16) {
                        // Trails I've Ridden Section
                        if !filteredRiddenTrails.isEmpty {
                            VStack(alignment: .center, spacing: 8) {
                                Text("Trails I've Ridden")
                                    .font(.headline)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)

                                ScrollView {
                                    VStack(spacing: 8) {
                                        ForEach(filteredRiddenTrails, id: \.self) { trail in
                                            NavigationLink(destination: LeaderBoardTrailView(trailId: trail.id, trailName: trail.name)) {
                                                TrailRow(trail: trail)
                                            }
                                            .buttonStyle(PlainButtonStyle())
                                        }
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 4)
                                }
                                .frame(maxHeight: 300)
                                Spacer()
                            }
                            .background(.gray.opacity(0.3))
                            .cornerRadius(10)
                            .padding(.horizontal)
                        }

                        // All Other Trails Section
                        if !filteredAllTrails.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(filteredRiddenTrails.isEmpty ? "All Trails" : "Other Trails")
                                    .font(.headline)
                                    .padding(.horizontal)
                                    .padding(.top, filteredRiddenTrails.isEmpty ? 0 : 8)

                                ForEach(filteredAllTrails, id: \.self) { trail in
                                    // Don't show trails that are already in "ridden" section
                                    if !trailsIHaveRidden.contains(where: { $0.id == trail.id }) {
                                        NavigationLink(destination: LeaderBoardTrailView(trailId: trail.id, trailName: trail.name)) {
                                            TrailRow(trail: trail)
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                        }
                    }
                    .padding(.vertical)
                }
            }
        }
        .task {
            await fetchTrails()
        }
    }

    private func fetchTrails() async {
        // Check if we have cached data first
        let hasCachedData = Cache.shared.nearbyTrailsIHaveRidden != nil && Cache.shared.allTrailNames != nil

        // Only show loading if we don't have cached data
        if !hasCachedData {
            isLoading = true
        }
        errorMessage = nil

        do {
            async let riddenTrails = APIService.shared.fetchTrailsIHaveRidden()
            async let allTrailNames = APIService.shared.fetchAllTrailsNames()

            trailsIHaveRidden = try await riddenTrails
            allTrails = try await allTrailNames

        } catch {
            print("❌ Error fetching trails: \(error)")
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}


func convertMsToHoursMinutesSeconds(ms: Int) -> String {
    let formatter = DateComponentsFormatter()
    formatter.allowedUnits = [.hour, .minute, .second]
    formatter.unitsStyle = .full
    formatter.zeroFormattingBehavior = .dropLeading
    
    let seconds = Double(ms) / 1000.0
    
    // Get formatted string and customize it
    if let formatted = formatter.string(from: seconds) {
        return formatted
            .replacingOccurrences(of: " hours", with: "hr")
            .replacingOccurrences(of: " hour", with: "hr")
            .replacingOccurrences(of: " minutes", with: "min")
            .replacingOccurrences(of: " minute", with: "min")
            .replacingOccurrences(of: " seconds", with: "sec")
            .replacingOccurrences(of: " second", with: "sec")
            .replacingOccurrences(of: ",", with: "")
    }
    
    return "0sec"
}

// MARK: - Trail Row
struct TrailRow: View {
    let trail :LeaderboardTrail

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(trail.name)
                    .font(.body)
                    .fontWeight(.medium)


                if (trail.myPosition != nil) {
                    Text("\(String(trail.myPosition!)) place")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                if (trail.myTimeMs != nil && trail.bestTimeMs != nil) {
                    Text("Me: \(convertMsToHoursMinutesSeconds(ms: trail.myTimeMs!)) | World Record: \(convertMsToHoursMinutesSeconds(ms: trail.bestTimeMs!))")
                        .font(.caption)
                }
                else if (trail.bestTimeMs != nil) {
                    Text("World record: \(convertMsToHoursMinutesSeconds(ms: trail.bestTimeMs!))")
                        .font(.caption)
                }
            }

            Spacer()

            if trail.hasRidden {
                if (trail.myPosition==1) {
                    Text("🥇")
                }
                else if (trail.myPosition==2) {
                    Text("🥈")
                }
                else if (trail.myPosition==3) {
                    Text("🥉")
                }
                else {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }
            }

            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
                .font(.caption)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(10)
        .shadow(radius: 1)
        .padding(.horizontal)
    }
}
