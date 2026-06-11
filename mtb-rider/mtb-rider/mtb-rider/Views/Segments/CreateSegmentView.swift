import SwiftUI

struct CreateSegmentView: View {
    let post: Post
    let onCreated: () -> Void

    @State private var segmentName: String = ""
    @State private var startIndex: Int = 0
    @State private var endIndex: Int
    @State private var selectedTrailId: UUID?
    @State private var isUploading: Bool = false
    @State private var showError: Bool = false
    @State private var errorMessage: String = ""

    @Environment(\.dismiss) private var dismiss

    private var rideCoords: [[Double]] {
        post.rideData.map { [$0.longitude, $0.latitude] }
    }

    private var startTimestamp: Date? {
        guard post.rideData.indices.contains(startIndex) else { return nil }
        return post.rideData[startIndex].timestamp
    }

    private var endTimestamp: Date? {
        guard post.rideData.indices.contains(endIndex) else { return nil }
        return post.rideData[endIndex].timestamp
    }

    private var segmentDurationMs: Int? {
        guard let s = startTimestamp, let e = endTimestamp else { return nil }
        let ms = Int(e.timeIntervalSince(s) * 1000)
        return ms > 0 ? ms : nil
    }

    init(post: Post, onCreated: @escaping () -> Void) {
        self.post = post
        self.onCreated = onCreated
        self._endIndex = State(initialValue: max(0, post.rideData.count - 1))
        self._selectedTrailId = State(initialValue: post.trails.first?.id)
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if !rideCoords.isEmpty {
                    CoordinateTrimView(
                        coordinates: rideCoords,
                        startIndex: $startIndex,
                        endIndex: $endIndex
                    )
                }

                Form {
                    Section(header: Text("Segment Details")) {
                        TextField("Segment name (e.g. Upper Gap Jump Line)", text: $segmentName)
                    }

                    if post.trails.count > 1 {
                        Section(header: Text("Trail")) {
                            Picker("Trail", selection: $selectedTrailId) {
                                Text("None").tag(Optional<UUID>.none)
                                ForEach(post.trails) { trail in
                                    Text(trail.name).tag(Optional(trail.id))
                                }
                            }
                        }
                    }

                    Section(header: Text("Preview")) {
                        HStack {
                            Text("Length")
                            Spacer()
                            Text(trimDistance(rideCoords, from: startIndex, to: endIndex))
                                .foregroundColor(.secondary)
                        }
                        if let ms = segmentDurationMs {
                            HStack {
                                Text("Your time")
                                Spacer()
                                Text(SegmentWithRides.formatDuration(ms: ms))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }

                Button(action: upload) {
                    if isUploading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Create Segment")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding()
                .background(segmentName.isEmpty ? Color.gray : AppColors.accentPrimary)
                .cornerRadius(Spacing.radiusMedium)
                .disabled(segmentName.isEmpty || isUploading)
                .padding(.horizontal)
                .padding(.bottom, 10)
            }
            .navigationTitle("New Segment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func upload() {
        guard !segmentName.isEmpty,
              let startTime = startTimestamp,
              let endTime = endTimestamp,
              let rideId = UUID(uuidString: post.ride.id),
              let trailId = selectedTrailId
        else { return }

        let coords = Array(rideCoords[startIndex...endIndex])
        isUploading = true

        Task {
            do {
                _ = try await APIService.shared.createSegment(
                    name: segmentName,
                    coordinates: coords,
                    trailId: trailId,
                    rideId: rideId,
                    startTime: startTime,
                    endTime: endTime
                )
                CacheManager.invalidateAllCaches()
                await MainActor.run {
                    isUploading = false
                    onCreated()
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                    isUploading = false
                }
            }
        }
    }
}
