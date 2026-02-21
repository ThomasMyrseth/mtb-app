import WidgetKit
import SwiftUI

// MARK: - Timeline Entry

struct RideStatsEntry: TimelineEntry {
    let date: Date
    let totalRideDistance: String
    let weeklyRideDistance: String
}

// MARK: - Provider (Shared)

struct Provider: TimelineProvider {

    func placeholder(in context: Context) -> RideStatsEntry {
        RideStatsEntry(date: .now, totalRideDistance: "1250.5", weeklyRideDistance: "45.2")
    }

    func getSnapshot(in context: Context, completion: @escaping (RideStatsEntry) -> Void) {
        let entry = createEntry()
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RideStatsEntry>) -> Void) {
        let entry = createEntry()
        
        // Update every hour
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
    
    private func createEntry() -> RideStatsEntry {
        let total = UserDefaults(suiteName: SharedDefaults.appGroup)?.string(forKey: SharedDefaults.totalDistanceKey) ?? "0.0"
        let weekly = UserDefaults(suiteName: SharedDefaults.appGroup)?.string(forKey: SharedDefaults.weeklyDistanceKey) ?? "0.0"
        
        return RideStatsEntry(date: .now, totalRideDistance: total, weeklyRideDistance: weekly)
    }
}

// MARK: - Views

struct WeeklyDistanceEntryView: View {
    var entry: Provider.Entry

    // Keep color separation: pick a different accent than TotalDistanceEntryView.
    // Swap this to whatever your “weekly” color is (neonBlue / neonGreen / etc).
    private var accent: Color { AppColors.neonBlue }

    var body: some View {
        VStack(spacing: 2) {

            // Header (tight spacing)
            Text("Weekly Distance")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.white.opacity(0.9))
                .minimumScaleFactor(0.7)

            Spacer(minLength: 8)

            // Dominant Number
            Text(entry.weeklyRideDistance)
                .font(.system(size: 56, weight: .bold, design: .rounded))
                .foregroundStyle(AppColors.neonBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            // KM at very bottom
            Text("km")
                .font(.caption2)
                .fontWeight(.medium)
                .foregroundStyle(AppColors.neonBlue)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .multilineTextAlignment(.center)
        .padding()
        .containerBackground(AppColors.neonOrange.gradient, for: .widget)
    }
}

struct TotalDistanceEntryView: View {
    var entry: Provider.Entry

    var body: some View {
        VStack(spacing: 2) {
            
            // Header (tight spacing)
            Text("Total Distance")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.white.opacity(0.9))

            Spacer(minLength: 8)
            
            // Dominant Number
            Text(entry.totalRideDistance)
                .font(.system(size: 56, weight: .bold, design: .rounded))
                .foregroundStyle(AppColors.neonOrange)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            
            // KM at very bottom
            Text("km")
                .font(.caption2)
                .fontWeight(.medium)
                .foregroundStyle(AppColors.neonOrange)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .multilineTextAlignment(.center)
        .padding()
        .containerBackground(AppColors.neonBlue.gradient, for: .widget)
    }
}

// MARK: - Widgets

struct WeeklyDistanceWidget: Widget {
    let kind: String = "WeeklyDistanceWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            WeeklyDistanceEntryView(entry: entry)
        }
        .configurationDisplayName("Weekly Distance")
        .description("Shows your ride distance for the current week.")
        .supportedFamilies([.systemSmall])
    }
}

struct TotalDistanceWidget: Widget {
    let kind: String = "TotalDistanceWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            TotalDistanceEntryView(entry: entry)
        }
        .configurationDisplayName("Total Distance")
        .description("Shows your total ride distance of all time.")
        .supportedFamilies([.systemSmall])
    }
}

// MARK: - Preview

#Preview("Weekly", as: .systemSmall) {
    WeeklyDistanceWidget()
} timeline: {
    RideStatsEntry(date: .now, totalRideDistance: "1200", weeklyRideDistance: "85.4")
}

#Preview("Total", as: .systemSmall) {
    TotalDistanceWidget()
} timeline: {
    RideStatsEntry(date: .now, totalRideDistance: "1200", weeklyRideDistance: "85.4")
}

