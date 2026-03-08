import SwiftUI
import HealthKit
struct MetricsView: View {
    @EnvironmentObject var workoutManager: WorkoutManager

    var body: some View {
        TimelineView(MetricsTimelineSchedule(from: workoutManager.builder?.startDate ?? Date())) { context in
            VStack(alignment: .leading) {
                ElapsedTimeView(elapsedTime: workoutManager.builder?.elapsedTime ?? 0, showSubseconds: context.cadence == .live)
                    .foregroundStyle(.yellow)
                
                if workoutManager.isBikeparkMode {
                    Text("Bikepark Mode")
                        .font(.headline)
                        .foregroundStyle(.green)
                } else {
                    if workoutManager.distance == 0 {
                        Text(Measurement(value: 0, unit: UnitLength.kilometers)
                                .formatted(.measurement(width: .abbreviated, usage: .road))
                                .replacingOccurrences(of: "0", with: "-"))
                    } else {
                        Text(Measurement(value: workoutManager.distance / 1000, unit: UnitLength.kilometers)
                                .formatted(.measurement(width: .abbreviated, usage: .road)))
                    }
                }
                
                HStack {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(.red)
                    if workoutManager.heartRate == 0 {
                        Text("-- bpm")
                    } else {
                        Text(workoutManager.heartRate.formatted(.number.precision(.fractionLength(0))) + " bpm")
                    }
                }
            }
            .font(.system(.title, design: .rounded).monospacedDigit().lowercaseSmallCaps())
            .frame(maxWidth: .infinity, alignment: .leading)
            .ignoresSafeArea(edges: .bottom)
            .scenePadding()
        }
    }
}

private struct MetricsTimelineSchedule: TimelineSchedule {
    var startDate: Date

    init(from startDate: Date) {
        self.startDate = startDate
    }

    func entries(from startDate: Date, mode: TimelineScheduleMode) -> PeriodicTimelineSchedule.Entries {
        PeriodicTimelineSchedule(from: self.startDate, by: (mode == .lowFrequency ? 1.0 : 1.0 / 30.0))
            .entries(from: startDate, mode: mode)
    }
}

struct ElapsedTimeView: View {
    var elapsedTime: TimeInterval = 0
    var showSubseconds: Bool = true
    @State private var timeFormatter = ElapsedTimeFormatter()

    var body: some View {
        Text(NSNumber(value: elapsedTime), formatter: timeFormatter)
            .fontWeight(.semibold)
    }
}

class ElapsedTimeFormatter: Formatter {
    let componentsFormatter: DateComponentsFormatter = {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.minute, .second]
        formatter.zeroFormattingBehavior = .pad
        return formatter
    }()

    override func string(for value: Any?) -> String? {
        guard let time = value as? TimeInterval else {
            return nil
        }

        guard let formattedString = componentsFormatter.string(from: time) else {
            return nil
        }

        return formattedString
    }
}
