import SwiftUI
import CoreLocation
import Combine

struct CompetitionRecordView: View {
    let competition: CompetitionWithEntries
    let segment: SegmentWithRides
    let startTime: Date

    @EnvironmentObject private var rideService: RideService
    @EnvironmentObject private var locationManager: NewLocationManager
    @Environment(\.dismiss) private var dismiss
    @AppStorage("unitSystem") private var unitSystemRaw: String = UnitSystem.metric.rawValue

    @State private var elapsed: TimeInterval = 0
    @State private var currentSpeed: Double = 0        // m/s
    @State private var distanceToFinish: Double = 0    // metres
    @State private var progressFraction: Double = 0
    @State private var submittedEntry: CompetitionEntry?
    @State private var showResult = false
    @State private var isSubmittingEntry = false
    @State private var displayTimer: Timer?

    private var unitSystem: UnitSystem { UnitSystem(rawValue: unitSystemRaw) ?? .metric }

    private var segmentEndCoordinate: CLLocation? {
        guard let last = segment.coordinates?.last, last.count >= 2 else { return nil }
        return CLLocation(latitude: last[1], longitude: last[0])
    }

    private var segmentStartCoordinate: CLLocation? {
        guard let first = segment.coordinates?.first, first.count >= 2 else { return nil }
        return CLLocation(latitude: first[1], longitude: first[0])
    }

    private var leaderTimeMs: Int? { competition.entries.first?.durationMs }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                Text(segment.name.uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(AppColors.accentPrimary)
                    .kerning(2)
                    .padding(.top, 48)

                Spacer()

                // Big timer
                Text(formatElapsed(elapsed))
                    .font(.system(size: 72, weight: .black, design: .monospaced))
                    .foregroundColor(.white)
                    .monospacedDigit()

                // Delta vs leader
                if let leadMs = leaderTimeMs {
                    let delta = elapsed - Double(leadMs) / 1000
                    Text(delta < 0
                         ? String(format: "%.1fs ahead", -delta)
                         : String(format: "+%.1fs behind leader", delta))
                        .font(.caption)
                        .foregroundColor(delta < 0 ? .green : .red)
                        .padding(.top, 4)
                }

                Spacer()

                // Progress bar + distance to finish
                VStack(spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.white.opacity(0.15))
                            RoundedRectangle(cornerRadius: 3)
                                .fill(AppColors.accentPrimary)
                                .frame(width: geo.size.width * progressFraction)
                        }
                    }
                    .frame(height: 6)
                    .padding(.horizontal, 32)

                    if distanceToFinish > 0 {
                        Text("~\(UnitConverter.formatDistance(distanceToFinish, system: unitSystem)) to finish")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                // Speed
                VStack(spacing: 2) {
                    Text(UnitConverter.formatSpeed(currentSpeed, system: unitSystem, addUnitSuffix: false))
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.white)
                    Text(UnitConverter.speedUnitLabel(system: unitSystem))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 24)

                Spacer()

                // End Ride
                Button(action: endRide) {
                    Text("End Ride")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white.opacity(0.1))
                        .foregroundColor(.white)
                        .cornerRadius(Spacing.radiusLarge)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 48)
            }
        }
        .onAppear(perform: setup)
        .onDisappear { displayTimer?.invalidate() }
        .onReceive(locationManager.$currentLocation.compactMap { $0 }) { location in
            updateLocation(location)
        }
        .fullScreenCover(isPresented: $showResult) {
            if let entry = submittedEntry {
                CompetitionResultView(
                    competition: competition,
                    entry: entry,
                    onGoAgain: { dismiss() },
                    onEndRide: { endRide() }
                )
            }
        }
    }

    private func setup() {
        displayTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            elapsed = Date().timeIntervalSince(startTime)
        }
        Task { try? await rideService.startNewRide(title: competition.name) }
    }

    private func updateLocation(_ location: CLLocation) {
        currentSpeed = max(0, location.speed)

        guard let endCoord = segmentEndCoordinate else { return }
        let distToEnd = location.distance(from: endCoord)
        distanceToFinish = distToEnd

        if let startCoord = segmentStartCoordinate {
            let totalDist = startCoord.distance(from: endCoord)
            if totalDist > 0 {
                progressFraction = min(1, max(0, (totalDist - distToEnd) / totalDist))
            }
        }

        if distToEnd <= 20 && !isSubmittingEntry && submittedEntry == nil {
            isSubmittingEntry = true
            let endTime = Date()
            Task { await submitEntry(endTime: endTime) }
        }
    }

    private func submitEntry(endTime: Date) async {
        do {
            let entry = try await APIService.shared.submitCompetitionEntry(
                competitionId: competition.id,
                startTime: startTime,
                endTime: endTime
            )
            await MainActor.run {
                // Stash so the ride upload can link back to this entry
                rideService.pendingCompetitionEntry = (competitionId: competition.id, entryId: entry.id)
                submittedEntry = entry
                showResult = true
                isSubmittingEntry = false
            }
        } catch {
            await MainActor.run { isSubmittingEntry = false }
        }
    }

    private func endRide() {
        displayTimer?.invalidate()
        Task {
            try? await rideService.endRide()
            await MainActor.run { dismiss() }
        }
    }

    private func formatElapsed(_ interval: TimeInterval) -> String {
        let centis = Int(interval * 100) % 100
        let s = Int(interval) % 60
        let m = Int(interval) / 60
        return m > 0
            ? String(format: "%d:%02d.%02d", m, s, centis)
            : String(format: "%d.%02d", s, centis)
    }
}
