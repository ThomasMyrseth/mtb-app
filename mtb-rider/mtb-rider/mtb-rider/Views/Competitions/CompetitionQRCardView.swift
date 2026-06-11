import SwiftUI
import CoreImage
import CoreImage.CIFilterBuiltins

struct CompetitionQRCardView: View {
    let competition: Competition
    let segment: SegmentWithRides
    var bestTimeMs: Int? = nil

    private let cardWidth: CGFloat = 360

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 4) {
                Text("SEGMENT CHALLENGE")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(AppColors.accentPrimary)
                    .kerning(2)
                Text(competition.name)
                    .font(.system(size: 22, weight: .black))
                    .foregroundColor(.black)
                Text(segment.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 12)

            // GPS Trace
            GPSTraceView(coordinates: segment.coordinates ?? [])
                .frame(height: 90)
                .padding(.horizontal, 20)

            // Divider
            Rectangle()
                .fill(Color(.systemGray5))
                .frame(height: 0.5)
                .padding(.vertical, 12)
                .padding(.horizontal, 20)

            // QR + Info row
            HStack(alignment: .top, spacing: 16) {
                // QR Code
                if let qrImage = generateQRCode() {
                    Image(uiImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 100, height: 100)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Scan with MTB Rider")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.black)
                    Text("\(formattedDate(competition.startsAt)) – \(formattedDate(competition.endsAt))")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    if let ms = bestTimeMs {
                        Spacer()
                        HStack(spacing: 4) {
                            Image(systemName: "trophy.fill")
                                .font(.system(size: 9))
                                .foregroundColor(AppColors.accentPrimary)
                            Text("Record: \(SegmentWithRides.formatDuration(ms: ms))")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.black)
                        }
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .background(Color.white)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.systemGray4), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)
    }

    private func generateQRCode() -> UIImage? {
        let url = "https://singletrackmtb.app/competition/\(competition.id.uuidString.lowercased())"
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(url.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    private func formattedDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f.string(from: date)
    }
}

// MARK: - GPS Trace

struct GPSTraceView: View {
    let coordinates: [[Double]]

    var body: some View {
        GeometryReader { geo in
            if coordinates.count > 1 {
                let points = normalizedPoints(in: geo.size)
                ZStack {
                    // Trace line
                    Path { path in
                        path.move(to: points[0])
                        for pt in points.dropFirst() { path.addLine(to: pt) }
                    }
                    .stroke(AppColors.accentPrimary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                    // Start dot
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)
                        .position(points.first ?? .zero)

                    // End dot
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .position(points.last ?? .zero)
                }
            }
        }
    }

    private func normalizedPoints(in size: CGSize) -> [CGPoint] {
        let lngs = coordinates.map { $0[0] }
        let lats = coordinates.map { $0[1] }
        guard let minLng = lngs.min(), let maxLng = lngs.max(),
              let minLat = lats.min(), let maxLat = lats.max(),
              maxLng > minLng || maxLat > minLat else {
            return coordinates.map { _ in CGPoint(x: size.width / 2, y: size.height / 2) }
        }
        let lngRange = max(maxLng - minLng, 0.0001)
        let latRange = max(maxLat - minLat, 0.0001)
        let padding: CGFloat = 12
        return coordinates.map { coord in
            let x = padding + CGFloat((coord[0] - minLng) / lngRange) * (size.width - padding * 2)
            // Latitude increases upward, so invert y
            let y = padding + CGFloat(1 - (coord[1] - minLat) / latRange) * (size.height - padding * 2)
            return CGPoint(x: x, y: y)
        }
    }
}
