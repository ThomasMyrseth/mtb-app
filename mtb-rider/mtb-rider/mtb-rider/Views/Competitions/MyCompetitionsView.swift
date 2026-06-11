import SwiftUI

struct MyCompetitionsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var myCompetitions: MyCompetitions?
    @State private var isLoading = true
    @State private var selectedCompetitionId: IdentifiableUUID?

    var body: some View {
        NavigationView {
            Group {
                if isLoading {
                    ProgressView("Loading...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let data = myCompetitions {
                    List {
                        if !data.created.isEmpty {
                            Section("Created by me") {
                                ForEach(data.created) { competition in
                                    CompetitionRow(competition: competition)
                                        .contentShape(Rectangle())
                                        .onTapGesture { selectedCompetitionId = IdentifiableUUID(id: competition.id) }
                                }
                            }
                        }
                        if !data.entered.isEmpty {
                            Section("Entered") {
                                ForEach(data.entered) { competition in
                                    CompetitionRow(competition: competition)
                                        .contentShape(Rectangle())
                                        .onTapGesture { selectedCompetitionId = IdentifiableUUID(id: competition.id) }
                                }
                            }
                        }
                        if data.created.isEmpty && data.entered.isEmpty {
                            ContentUnavailableView(
                                "No competitions yet",
                                systemImage: "flag.checkered",
                                description: Text("Create one from your profile or scan a QR code to enter.")
                            )
                        }
                    }
                }
            }
            .navigationTitle("My Competitions")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task { await load() }
            .sheet(item: $selectedCompetitionId) { wrapper in
                CompetitionView(competitionId: wrapper.id)
            }
        }
    }

    private func load() async {
        isLoading = true
        myCompetitions = try? await APIService.shared.fetchMyCompetitions()
        isLoading = false
    }
}

private struct CompetitionRow: View {
    let competition: Competition

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(competition.name)
                    .fontWeight(.semibold)
                Spacer()
                statusBadge
            }
            Text("\(formattedDate(competition.startsAt)) – \(formattedDate(competition.endsAt))")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 2)
    }

    private var statusBadge: some View {
        let (label, color): (String, Color) = {
            if competition.isExpired { return ("Ended", .secondary) }
            if competition.isActive  { return ("Live", .green) }
            return ("Upcoming", .orange)
        }()
        return Text(label)
            .font(.caption2)
            .fontWeight(.bold)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .foregroundColor(color)
            .cornerRadius(6)
    }

    private func formattedDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f.string(from: date)
    }
}
