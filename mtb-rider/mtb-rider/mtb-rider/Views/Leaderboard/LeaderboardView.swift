import SwiftUI

struct LeaderboardView: View {
    @State private var selectedTrailId: String?
    private var locationManager :NewLocationManager = NewLocationManager.shared
    @State private var leaderboard: Leaderboard?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingScanner = false
    @State private var scannedCompetitionId: IdentifiableUUID?

    var body: some View {
        NavigationView {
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
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: { showingScanner = true }) {
                            Image(systemName: "qrcode.viewfinder")
                        }
                    }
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
        }
        .onAppear {
            locationManager.requestBasicTracking()
        }
        .onDisappear {
            locationManager.releaseBasicTracking()
        }
        .sheet(isPresented: $showingScanner) {
            QRScannerView { uuid in
                scannedCompetitionId = IdentifiableUUID(id: uuid)
            }
        }
        .sheet(item: $scannedCompetitionId) { wrapper in
            CompetitionView(competitionId: wrapper.id)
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
            VStack(spacing: Spacing.xl) {
                // Trail Header
                TrailHeaderCard(trail: leaderboard.trail)

                // User's Position (if they have one)
                if let myEntry = leaderboard.myEntry, let myPosition = leaderboard.myPosition {
                    MyPositionCard(entry: myEntry, position: myPosition)
                }

                // Top Entries
                VStack(alignment: .leading, spacing: Spacing.md) {
                    Text("Top Riders")
                        .font(.headline)
                        .padding(.horizontal, Spacing.lg)

                    ForEach(Array(leaderboard.topEntries.enumerated()), id: \.element.id) { index, post in
                        LeaderboardEntryRow(
                            position: index + 1,
                            post: post
                        )
                    }
                }
            }
            .padding(.vertical, Spacing.lg)
        }
    }
}

// MARK: - Trail Header Card
struct TrailHeaderCard: View {
    let trail: Trail

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(trail.name)
                .font(.title2)
                .fontWeight(.bold)

            Text(trail.description)
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack {
                Label(trail.displayValue.displayName, systemImage: "chart.bar.fill")
                    .font(.caption)
                    .padding(.horizontal, Spacing.sm)
                    .padding(.vertical, Spacing.xs)
                    .background(difficultyColor(for: trail.displayValue).opacity(0.2))
                    .foregroundColor(difficultyColor(for: trail.displayValue))
                    .cornerRadius(Spacing.radiusSmall)

                Label(trail.styleType.displayName, systemImage: "bicycle")
                    .font(.caption)
                    .padding(.horizontal, Spacing.sm)
                    .padding(.vertical, Spacing.xs)
                    .background(AppColors.accentPrimary.opacity(0.2))
                    .foregroundColor(AppColors.accentPrimary)
                    .cornerRadius(Spacing.radiusSmall)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.lg)
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusMedium)
        .shadow(radius: 2)
        .padding(.horizontal, Spacing.lg)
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

// MARK: - My Position Card
struct MyPositionCard: View {
    let entry: Post
    let position: Int

    var body: some View {
        VStack(spacing: Spacing.md) {
            HStack {
                Text("Your Best Time")
                    .font(.headline)
                Spacer()
                Text("#\(position)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(AppColors.accentPrimary)
            }

            HStack(spacing: Spacing.lg) {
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

                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(entry.user.fullName)
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    Text(formatDuration(entry.ride.totalDuration))
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(AppColors.accentPrimary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: Spacing.xs) {
                    Text(entry.ride.formattedDistance)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    if let topSpeed = entry.ride.topSpeed, topSpeed > 0 {
                        let systemStr = UserDefaults.standard.string(forKey: "unitSystem") ?? UnitSystem.metric.rawValue
                        let system = UnitSystem(rawValue: systemStr) ?? .metric
                        Text(UnitConverter.formatSpeed(topSpeed, system: system))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding(Spacing.lg)
        .background(AppColors.accentPrimary.opacity(0.1))
        .cornerRadius(Spacing.radiusMedium)
        .overlay(
            RoundedRectangle(cornerRadius: Spacing.radiusMedium)
                .stroke(AppColors.accentPrimary, lineWidth: 2)
        )
        .padding(.horizontal, Spacing.lg)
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
        HStack(spacing: Spacing.md) {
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

            VStack(alignment: .leading, spacing: Spacing.xs) {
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

            VStack(alignment: .trailing, spacing: Spacing.xs) {
                Text(formatDuration(post.ride.totalDuration))
                    .font(.headline)
                    .fontWeight(.bold)

                Text(post.ride.formattedDistance)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(Spacing.lg)
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusMedium)
        .shadow(radius: 1)
        .padding(.horizontal, Spacing.lg)
    }

    private func medalColor(for position: Int) -> Color {
        switch position {
        case 1: return AppColors.medal1st
        case 2: return AppColors.medal2nd
        case 3: return AppColors.medal3rd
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
        VStack(spacing: Spacing.lg) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 50))
                .foregroundColor(.orange)

            Text("Error")
                .font(.headline)

            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.lg)

            Button(action: retryAction) {
                Text("Retry")
                    .fontWeight(.semibold)
                    .frame(minWidth: 120)
            }
            .primaryStyle()
        }
        .padding(Spacing.lg)
    }
}

// MARK: - Trail Search View
struct TrailSearchView: View {
    @Binding var selectedTrailId: String?
    @State private var searchText = ""
    @State private var trailsIHaveRidden: [LeaderboardTrail] = []
    @State private var nearbyTrailNames: [LeaderboardTrail] = []
    @State private var allTrails: [LeaderboardTrail] = []
    @State private var segmentsIHaveRidden: [SegmentWithRides] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    @ObservedObject var locationManager = NewLocationManager.shared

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

    var filteredSegments: [SegmentWithRides] {
        if searchText.isEmpty { return segmentsIHaveRidden }
        return segmentsIHaveRidden.filter { $0.name.lowercased().contains(searchText.lowercased()) }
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
            .padding(Spacing.lg)
            .background(AppColors.backgroundTertiary)
            .cornerRadius(Spacing.radiusMedium)
            .padding(Spacing.lg)

            if isLoading {
                VStack(spacing: Spacing.md) {
                    ProgressView()
                    Text("Finding your location and trails...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(Spacing.lg)
            } else if let errorMessage = errorMessage {
                VStack(spacing: Spacing.md) {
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
                .padding(Spacing.lg)
            } else {
                ScrollView {
                    VStack(alignment: .center, spacing: Spacing.lg) {
                        // Trails I've Ridden Section
                        if !filteredRiddenTrails.isEmpty {
                            VStack(alignment: .leading, spacing: Spacing.sm) {
                                Text("Trails I've Ridden")
                                    .font(.headline)
                                    .padding(.horizontal, Spacing.lg)

                                ForEach(filteredRiddenTrails, id: \.self) { trail in
                                    NavigationLink(destination: LeaderBoardTrailView(trailId: trail.id, trailName: trail.name)) {
                                        TrailRow(trail: trail)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                        }
                        
                        // Segments I've Ridden Section
                        if !filteredSegments.isEmpty {
                            VStack(alignment: .leading, spacing: Spacing.sm) {
                                Text("Segments I've Ridden")
                                    .font(.headline)
                                    .padding(.horizontal, Spacing.lg)

                                ForEach(filteredSegments) { segment in
                                    NavigationLink(destination: LeaderBoardSegmentView(
                                        segmentId: segment.id.uuidString,
                                        segmentName: segment.name
                                    )) {
                                        SegmentRow(segment: segment)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                        }

                        // All Other Trails Section
                        if !filteredAllTrails.isEmpty {
                            VStack(alignment: .leading, spacing: Spacing.sm) {
                                Text((filteredRiddenTrails.isEmpty && filteredSegments.isEmpty) ? "All Trails" : "Other Trails")
                                    .font(.headline)
                                    .padding(.horizontal, Spacing.lg)
                                    .padding(.top, (filteredRiddenTrails.isEmpty && filteredSegments.isEmpty) ? 0 : Spacing.sm)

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
                    .padding(.vertical, Spacing.lg)
                }
            }
        }
        .task {
            isLoading = true
            await fetchTrails()
        }
    }

    private func fetchTrails() async {
        // Wait for location if needed (max 5 seconds)
        if locationManager.currentLocation == nil {
            print("⏳ Waiting for location in LeaderboardView...")
            // Simple polling for a few seconds
            for _ in 0..<10 {
                if locationManager.currentLocation != nil { break }
                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5s
            }
        }
        
        if let loc = locationManager.currentLocation {
            print("📍 LeaderboardView using location: \(loc)")
        } else {
            print("⚠️ User location still nil after waiting, fetching trails might return empty results or defaults")
        }

        do {
            trailsIHaveRidden = try await APIService.shared.fetchTrailsIHaveRidden()
            nearbyTrailNames = try await APIService.shared.fetchNearbyTrailsNames()
            allTrails = nearbyTrailNames
            segmentsIHaveRidden = (try? await APIService.shared.fetchSegmentsRiddenByUser()) ?? []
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

// MARK: - Segment Row
struct SegmentRow: View {
    let segment: SegmentWithRides

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(segment.name)
                    .font(.body)
                    .fontWeight(.medium)

                Text("\(segment.rideCount) rides")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: "flag.checkered")
                .foregroundColor(AppColors.accentPrimary)
                .font(.caption)

            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
                .font(.caption)
        }
        .padding(Spacing.lg)
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusMedium)
        .shadow(radius: 1)
        .padding(.horizontal, Spacing.lg)
    }
}

// MARK: - Trail Row
struct TrailRow: View {
    let trail :LeaderboardTrail

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: Spacing.xs) {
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
                    Text("\(String(trail.myPosition ?? 0))")
                }
            }

            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
                .font(.caption)
        }
        .padding(Spacing.lg)
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusMedium)
        .shadow(radius: 1)
        .padding(.horizontal, Spacing.lg)
    }
}
