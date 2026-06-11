import SwiftUI

struct CreateCompetitionView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var step = 1
    @State private var selectedSegment: SegmentWithRides?
    @State private var name = ""
    @State private var description = ""
    @State private var startsAt = Date()
    @State private var endsAt = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    @State private var isCreating = false
    @State private var createdCompetition: Competition?
    @State private var errorMessage: String?

    var body: some View {
        NavigationView {
            Group {
                switch step {
                case 1: segmentSearchStep
                case 2: detailsStep
                case 3:
                    if let competition = createdCompetition, let segment = selectedSegment {
                        CompetitionQRCardPreviewStep(competition: competition, segment: segment, onDone: { dismiss() })
                    }
                default: EmptyView()
                }
            }
            .navigationTitle(stepTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if step == 1 {
                        Button("Cancel") { dismiss() }
                    } else if step < 3 {
                        Button("Back") { step -= 1 }
                    }
                }
            }
        }
    }

    private var stepTitle: String {
        switch step {
        case 1: return "Select Segment"
        case 2: return "Competition Details"
        case 3: return "Your QR Code"
        default: return ""
        }
    }

    // MARK: - Step 1: Segment Search

    private var segmentSearchStep: some View {
        SegmentSearchView { segment in
            selectedSegment = segment
            step = 2
        }
    }

    // MARK: - Step 2: Details Form

    private var detailsStep: some View {
        Form {
            Section("Competition") {
                TextField("Name", text: $name)
                TextField("Description (optional)", text: $description, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }
            Section("Segment") {
                if let segment = selectedSegment {
                    LabeledContent("Segment", value: segment.name)
                }
            }
            Section("Schedule") {
                DatePicker("Opens", selection: $startsAt, displayedComponents: [.date])
                DatePicker("Closes", selection: $endsAt, in: startsAt..., displayedComponents: [.date])
            }
            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button(action: generateQR) {
                Group {
                    if isCreating {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Generate QR Code")
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(name.isEmpty ? Color.gray : AppColors.accentPrimary)
                .foregroundColor(.white)
                .cornerRadius(Spacing.radiusLarge)
            }
            .disabled(name.isEmpty || isCreating)
            .padding(Spacing.lg)
        }
    }

    private func generateQR() {
        guard let segment = selectedSegment else { return }
        isCreating = true
        errorMessage = nil
        Task {
            do {
                let competition = try await APIService.shared.createCompetition(
                    name: name,
                    description: description.isEmpty ? nil : description,
                    segmentId: segment.id,
                    startsAt: startsAt,
                    endsAt: endsAt
                )
                await MainActor.run {
                    createdCompetition = competition
                    isCreating = false
                    step = 3
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isCreating = false
                }
            }
        }
    }
}

// MARK: - Step 3: QR Preview + Share

private struct CompetitionQRCardPreviewStep: View {
    let competition: Competition
    let segment: SegmentWithRides
    let onDone: () -> Void
    @State private var showShareSheet = false
    @State private var shareItems: [Any] = []

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                CompetitionQRCardView(competition: competition, segment: segment)
                    .padding(.horizontal, Spacing.lg)
                    .padding(.top, Spacing.lg)

                VStack(spacing: Spacing.sm) {
                    Button(action: { shareAs(.pdf) }) {
                        Label("Share PDF", systemImage: "arrow.up.doc")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.black)
                            .foregroundColor(.white)
                            .cornerRadius(Spacing.radiusLarge)
                    }
                    Button(action: { shareAs(.png) }) {
                        Label("Share PNG", systemImage: "photo")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppColors.backgroundSecondary)
                            .cornerRadius(Spacing.radiusLarge)
                    }
                    Button(action: copyLink) {
                        Label("Copy Link", systemImage: "link")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppColors.backgroundSecondary)
                            .cornerRadius(Spacing.radiusLarge)
                    }
                    Button(action: onDone) {
                        Text("Done")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppColors.accentPrimary)
                            .foregroundColor(.white)
                            .cornerRadius(Spacing.radiusLarge)
                    }
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.lg)
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: shareItems)
        }
    }

    private func copyLink() {
        UIPasteboard.general.string = "https://singletrackmtb.app/competition/\(competition.id.uuidString.lowercased())"
    }

    enum ExportFormat { case pdf, png }

    private func shareAs(_ format: ExportFormat) {
        let card = CompetitionQRCardView(competition: competition, segment: segment)
        let renderer = ImageRenderer(content: card.frame(width: 400))
        renderer.scale = UIScreen.main.scale
        switch format {
        case .png:
            guard let image = renderer.uiImage else { return }
            shareItems = [image]
            showShareSheet = true
        case .pdf:
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("\(competition.name.replacingOccurrences(of: " ", with: "_")).pdf")
            renderer.render { size, context in
                var box = CGRect(origin: .zero, size: size)
                guard let pdf = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
                pdf.beginPDFPage(nil)
                context(pdf)
                pdf.endPDFPage()
                pdf.closePDF()
            }
            shareItems = [url]
            showShareSheet = true
        }
    }
}

// MARK: - Segment Search

private struct SegmentSearchView: View {
    let onSelect: (SegmentWithRides) -> Void
    @State private var query = ""
    @State private var segments: [SegmentWithRides] = []
    @State private var isLoading = false

    var filtered: [SegmentWithRides] {
        guard !query.isEmpty else { return segments }
        return segments.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        List {
            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            } else {
                ForEach(filtered) { segment in
                    Button(action: { onSelect(segment) }) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(segment.name)
                                .fontWeight(.semibold)
                            Text("\(String(format: "%.1f", (segment.coordinates?.count ?? 0) > 0 ? 0.0 : 0.0)) km · \(segment.rideCount) rides")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .foregroundColor(.primary)
                }
            }
        }
        .searchable(text: $query, prompt: "Search segments")
        .task { await loadSegments() }
    }

    private func loadSegments() async {
        isLoading = true
        defer { isLoading = false }
        segments = (try? await APIService.shared.fetchSegmentsRiddenByUser()) ?? []
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uvc: UIActivityViewController, context: Context) {}
}
