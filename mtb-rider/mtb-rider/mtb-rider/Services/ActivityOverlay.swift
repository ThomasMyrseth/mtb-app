import SwiftUI
import Photos

// MARK: - Identifiable Image Wrapper

struct IdentifiableImage: Identifiable {
    let id = UUID()
    let image: UIImage
}

// MARK: - ActivityOverlayCard

struct ActivityOverlayCard: View {
    let post: Post
    let backgroundImage: UIImage?

    var body: some View {
        ZStack(alignment: .top) {
            backgroundLayer

            VStack(spacing: 0) {
                headerView
                    .padding(.top, 100)

                Spacer()

                RouteCanvasView(points: post.rideData)
                    .frame(maxWidth: .infinity)
                    .frame(height: 800)
                    .padding(.horizontal, 80)

                Spacer()

                VStack(spacing: 36) {
                    statsPill
                    footerView
                }
                .padding(.bottom, 80)
            }
            .frame(width: 1080, height: 1920)
        }
        .frame(width: 1080, height: 1920)
    }

    // MARK: Background

    @ViewBuilder
    private var backgroundLayer: some View {
        if let bg = backgroundImage {
            Image(uiImage: bg)
                .resizable()
                .scaledToFill()
                .frame(width: 1080, height: 1920)
                .clipped()
        } else {
            LinearGradient(
                colors: [Color(hex: "0D0D0D"), Color(hex: "1A1A1A")],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: 1080, height: 1920)
        }
    }

    // MARK: Header

    private var headerView: some View {
        HStack {
            Text("SINGLETRACK MTB")
                .font(.system(size: 38, weight: .black, design: .rounded))
                .foregroundColor(Color(hex: "32D618"))
                .kerning(3)
            Spacer()
            Text(post.user.fullName)
                .font(.system(size: 32, weight: .semibold))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 44)
        .padding(.vertical, 22)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .padding(.horizontal, 80)
    }

    // MARK: Stats Pill

    private var statsPill: some View {
        VStack(alignment: .leading, spacing: 32) {
            statsRows
            if !post.trails.isEmpty {
                trailChips
            }
        }
        .padding(.horizontal, 52)
        .padding(.vertical, 44)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 40))
        .padding(.horizontal, 60)
    }

    @ViewBuilder
    private var statsRows: some View {
        let ride = post.ride

        HStack(spacing: 0) {
            ShareStatChip(value: ride.formattedDistance, label: "Distance")
            Spacer()
            ShareStatChip(value: ride.formattedDuration, label: "Duration")
        }

        if (ride.topSpeed ?? 0) > 0 || ride.formattedAirtime != nil {
            HStack(spacing: 0) {
                if (ride.topSpeed ?? 0) > 0 {
                    ShareStatChip(value: ride.formattedTopSpeed, label: "Top Speed")
                }
                if (ride.topSpeed ?? 0) > 0 && ride.formattedAirtime != nil {
                    Spacer()
                }
                if let airtime = ride.formattedAirtime {
                    ShareStatChip(value: airtime, label: "Airtime")
                }
            }
        }
    }

    private var trailChips: some View {
        HStack(spacing: 16) {
            ForEach(Array(post.trails.prefix(4))) { trail in
                HStack(spacing: 10) {
                    Circle()
                        .fill(trailDifficultyColor(trail))
                        .frame(width: 10, height: 10)
                    Text(trail.name)
                        .font(.system(size: 24))
                        .foregroundColor(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.05))
                .clipShape(Capsule())
            }
        }
    }

    // MARK: Footer

    private var footerView: some View {
        VStack(spacing: 20) {
            if let startTime = post.ride.startTime {
                HStack {
                    Text(startTime, format: .dateTime.day().month(.wide).year())
                        .font(.system(size: 28))
                        .foregroundColor(.white.opacity(0.55))
                    Spacer()
                }
                .padding(.horizontal, 80)
            }
            Rectangle()
                .fill(Color(hex: "32D618"))
                .frame(height: 3)
                .padding(.horizontal, 80)
        }
    }

    private func trailDifficultyColor(_ trail: Trail) -> Color {
        switch trail.displayValue {
        case .easy:         return .green
        case .intermediate: return .yellow
        case .hard:         return .red
        case .extreme:      return .black
        case .unknown:      return .gray
        }
    }
}

// MARK: - Route Canvas

private struct RouteCanvasView: View {
    let points: [SimplifiedRidePoint]

    var body: some View {
        Canvas { ctx, size in
            guard points.count > 1,
                  let minLat = points.map(\.latitude).min(),
                  let maxLat = points.map(\.latitude).max(),
                  let minLon = points.map(\.longitude).min(),
                  let maxLon = points.map(\.longitude).max() else { return }

            let latRange = max(maxLat - minLat, 0.0001)
            let lonRange = max(maxLon - minLon, 0.0001)
            let pad: Double = 0.08

            func cgPoint(_ p: SimplifiedRidePoint) -> CGPoint {
                let nx = (p.longitude - minLon) / lonRange
                let ny = 1.0 - (p.latitude - minLat) / latRange
                return CGPoint(
                    x: size.width * pad + nx * size.width * (1 - pad * 2),
                    y: size.height * pad + ny * size.height * (1 - pad * 2)
                )
            }

            var path = Path()
            path.move(to: cgPoint(points[0]))
            for p in points.dropFirst() {
                path.addLine(to: cgPoint(p))
            }

            // Heatmap glow — wide cyan at low opacity
            ctx.stroke(path, with: .color(Color(hex: "00D8FF").opacity(0.10)),
                       style: StrokeStyle(lineWidth: 40, lineCap: .round, lineJoin: .round))
            // Core stroke — bright cyan
            ctx.stroke(path, with: .color(Color(hex: "33F2FF")),
                       style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
        }
    }
}

// MARK: - Stat Chip

private struct ShareStatChip: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(value)
                .font(.system(size: 54, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 26))
                .foregroundColor(.white.opacity(0.55))
        }
    }
}

// MARK: - Export

@MainActor
func renderShareCard(post: Post) async -> UIImage {
    var backgroundImage: UIImage? = nil
    if let urlString = post.ride.images.first,
       let url = URL(string: urlString),
       let (data, _) = try? await URLSession.shared.data(from: url) {
        backgroundImage = UIImage(data: data)
    }
    let card = ActivityOverlayCard(post: post, backgroundImage: backgroundImage)
    let renderer = ImageRenderer(content: card)
    renderer.proposedSize = .init(width: 1080, height: 1920)
    renderer.scale = 1.0
    return renderer.uiImage ?? UIImage()
}

func presentShareSheet(image: UIImage) {
    guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
          let rootVC = windowScene.windows.first?.rootViewController else { return }
    var topVC = rootVC
    while let presented = topVC.presentedViewController { topVC = presented }
    let vc = UIActivityViewController(activityItems: [image], applicationActivities: nil)
    vc.popoverPresentationController?.sourceView = topVC.view
    topVC.present(vc, animated: true)
}

func saveToPhotoLibrary(_ image: UIImage) async -> Bool {
    let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
    guard status == .authorized || status == .limited else { return false }
    return await withCheckedContinuation { continuation in
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }) { success, _ in
            continuation.resume(returning: success)
        }
    }
}

// MARK: - Share Preview Sheet

struct SharePreviewSheet: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss
    @State private var isSaving = false
    @State private var saved = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 20) {
                // Top bar
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(10)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Circle())
                    }
                    Spacer()
                    Text("Post this where you feel like!")
                        .font(.headline)
                        .foregroundColor(.white)
                    Spacer()
                    Color.clear.frame(width: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)

                // Preview image
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(CGSize(width: 9, height: 16), contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .padding(.horizontal, 20)

                Spacer()

                // Action buttons
                HStack(spacing: 12) {
                    Button {
                        guard !isSaving && !saved else { return }
                        isSaving = true
                        Task {
                            let success = await saveToPhotoLibrary(image)
                            isSaving = false
                            saved = success
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if isSaving {
                                ProgressView().tint(.white).scaleEffect(0.85)
                            } else {
                                Image(systemName: saved ? "checkmark" : "square.and.arrow.down")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            Text(saved ? "Saved!" : "Save")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(saved ? Color.green.opacity(0.85) : Color.white.opacity(0.15))
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .animation(.easeInOut(duration: 0.2), value: saved)

                    Button {
                        presentShareSheet(image: image)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Share")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color(hex: "32D618"))
                        .foregroundColor(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 34)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
    }
}
