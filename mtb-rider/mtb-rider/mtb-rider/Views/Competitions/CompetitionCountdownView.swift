import SwiftUI
import AudioToolbox
import Combine

struct CompetitionCountdownView: View {
    let competition: CompetitionWithEntries
    let segment: SegmentWithRides
    @Environment(\.dismiss) private var dismiss
    @State private var count = 10
    @State private var startTime: Date?
    @State private var showRecording = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 24) {
                Text(competition.name)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(AppColors.accentPrimary)
                    .kerning(2)
                    .textCase(.uppercase)

                Text(count > 0 ? "\(count)" : "GO!")
                    .font(.system(size: 96, weight: .black, design: .rounded))
                    .foregroundColor(count > 0 ? .white : AppColors.accentPrimary)
                    .contentTransition(.numericText())
                    .animation(.spring(duration: 0.3), value: count)

                Text(count > 0 ? "Get ready…" : "Race!")
                    .font(.headline)
                    .foregroundColor(.secondary)

                if count > 0 {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.secondary)
                        .padding(.top, 16)
                }
            }
        }
        .onReceive(timer) { _ in
            if count > 0 {
                beep(isFinal: count == 1)
                count -= 1
            } else if startTime == nil {
                startTime = Date()
                showRecording = true
            }
        }
        .fullScreenCover(isPresented: $showRecording) {
            if let startTime {
                CompetitionRecordView(
                    competition: competition,
                    segment: segment,
                    startTime: startTime
                )
            }
        }
        .onAppear { beep(isFinal: false) }
    }

    private func beep(isFinal: Bool) {
        // 1057 = short low beep, 1022 = camera shutter (louder final)
        AudioServicesPlaySystemSound(isFinal ? 1022 : 1057)
    }
}
