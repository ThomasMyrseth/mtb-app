import SwiftUI
import MapKit
import CoreLocation

// MARK: - Map

struct CoordinateMapView: View {
    let coordinates: [[Double]]  // [lon, lat] pairs
    var startIndex: Int = 0
    var endIndex: Int? = nil

    private var effectiveEnd: Int {
        min(endIndex ?? (coordinates.count - 1), coordinates.count - 1)
    }

    private func toCL(_ slice: ArraySlice<[Double]>) -> [CLLocationCoordinate2D] {
        slice.compactMap { c in
            guard c.count >= 2 else { return nil }
            return CLLocationCoordinate2D(latitude: c[1], longitude: c[0])
        }
    }

    private var allCL: [CLLocationCoordinate2D] { toCL(coordinates[...]) }

    private var startSegment: [CLLocationCoordinate2D] {
        guard startIndex > 0, startIndex < coordinates.count else { return [] }
        return toCL(coordinates[0...startIndex])
    }

    private var activeSegment: [CLLocationCoordinate2D] {
        guard !coordinates.isEmpty else { return [] }
        let s = max(0, min(startIndex, coordinates.count - 1))
        let e = max(s, effectiveEnd)
        return toCL(coordinates[s...e])
    }

    private var endSegment: [CLLocationCoordinate2D] {
        let last = coordinates.count - 1
        guard effectiveEnd < last, effectiveEnd >= 0 else { return [] }
        return toCL(coordinates[effectiveEnd...last])
    }

    private var region: MKCoordinateRegion {
        let coords = allCL
        guard !coords.isEmpty else { return MKCoordinateRegion() }
        var minLat = coords[0].latitude, maxLat = coords[0].latitude
        var minLon = coords[0].longitude, maxLon = coords[0].longitude
        for c in coords {
            minLat = min(minLat, c.latitude); maxLat = max(maxLat, c.latitude)
            minLon = min(minLon, c.longitude); maxLon = max(maxLon, c.longitude)
        }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(
                latitudeDelta: max((maxLat - minLat) * 1.4, 0.002),
                longitudeDelta: max((maxLon - minLon) * 1.4, 0.002)
            )
        )
    }

    var body: some View {
        Map(initialPosition: .region(region)) {
            if startSegment.count >= 2 {
                MapPolyline(coordinates: startSegment)
                    .stroke(AppColors.accentPrimary.opacity(0.25), lineWidth: 3)
            }
            if activeSegment.count >= 2 {
                MapPolyline(coordinates: activeSegment)
                    .stroke(AppColors.accentPrimary, lineWidth: 3)
            }
            if endSegment.count >= 2 {
                MapPolyline(coordinates: endSegment)
                    .stroke(AppColors.accentPrimary.opacity(0.25), lineWidth: 3)
            }
            if let start = activeSegment.first {
                Annotation("", coordinate: start) {
                    Circle().fill(.green).frame(width: 10, height: 10)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                }
            }
            if let end = activeSegment.last {
                Annotation("", coordinate: end) {
                    Circle().fill(AppColors.danger).frame(width: 10, height: 10)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic))
        .disabled(true)
    }
}

// MARK: - Map + Trim Sliders

struct CoordinateTrimView: View {
    let coordinates: [[Double]]
    @Binding var startIndex: Int
    @Binding var endIndex: Int

    var body: some View {
        VStack(spacing: 0) {
            CoordinateMapView(
                coordinates: coordinates,
                startIndex: startIndex,
                endIndex: endIndex
            )
            .frame(height: 180)
            .cornerRadius(12)
            .clipped()
            .padding(.horizontal)
            .padding(.top, 8)

            VStack(spacing: 10) {
                HStack {
                    Text("Trim start").font(.subheadline)
                    Spacer()
                    Text(trimDistance(coordinates, from: 0, to: startIndex))
                        .font(.caption).foregroundColor(.secondary)
                }
                Slider(
                    value: Binding(
                        get: { Double(startIndex) },
                        set: { startIndex = min(Int($0), endIndex - 1) }
                    ),
                    in: 0...Double(max(1, coordinates.count / 2)),
                    step: 1
                )
                .accentColor(AppColors.accentPrimary)

                HStack {
                    Text("Trim end").font(.subheadline)
                    Spacer()
                    Text(trimDistance(coordinates, from: endIndex, to: coordinates.count - 1))
                        .font(.caption).foregroundColor(.secondary)
                }
                Slider(
                    value: Binding(
                        get: { Double(coordinates.count - 1 - endIndex) },
                        set: { endIndex = max(startIndex + 1, coordinates.count - 1 - Int($0)) }
                    ),
                    in: 0...Double(max(1, coordinates.count / 2)),
                    step: 1
                )
                .accentColor(AppColors.accentPrimary)
            }
            .padding(.horizontal)
            .padding(.top, 8)
        }
    }
}

// MARK: - Helper

func trimDistance(_ coords: [[Double]], from: Int, to: Int) -> String {
    guard from < to, to < coords.count else { return "0 m" }
    var d = 0.0
    for i in (from + 1)...to {
        guard coords[i - 1].count >= 2, coords[i].count >= 2 else { continue }
        let a = CLLocation(latitude: coords[i - 1][1], longitude: coords[i - 1][0])
        let b = CLLocation(latitude: coords[i][1], longitude: coords[i][0])
        d += a.distance(from: b)
    }
    return d < 1000 ? String(format: "~%.0f m", d) : String(format: "~%.1f km", d / 1000)
}
