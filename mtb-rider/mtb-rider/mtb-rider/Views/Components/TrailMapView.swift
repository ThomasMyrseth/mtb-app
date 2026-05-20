import SwiftUI
import CoreLocation
import MapLibre

struct TrailMapView: View {
    let trail: Trail
    @State private var isFullscreen = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            _TrailMapRepresentable(trail: trail)
            Button { isFullscreen = true } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(Spacing.sm)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: Spacing.radiusSmall))
            }
            .padding(Spacing.md)
        }
        .fullScreenCover(isPresented: $isFullscreen) {
            ZStack(alignment: .topTrailing) {
                _TrailMapRepresentable(trail: trail)
                    .ignoresSafeArea()
                Button { isFullscreen = false } label: {
                    Image(systemName: "xmark")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .padding(Spacing.sm)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: Spacing.radiusSmall))
                }
                .padding(Spacing.md)
            }
        }
    }
}

private struct _TrailMapRepresentable: UIViewRepresentable {
    let trail: Trail

    func makeUIView(context: Context) -> MLNMapView {
        let isDark = UITraitCollection.current.userInterfaceStyle == .dark
        let styleName = isDark ? "dark" : "liberty"
        let mapView = MLNMapView(
            frame: .zero,
            styleURL: URL(string: "https://tiles.openfreemap.org/styles/\(styleName)")!
        )
        mapView.delegate = context.coordinator
        mapView.attributionButton.isHidden = true
        mapView.logoView.isHidden = true
        mapView.showsUserLocation = true
        return mapView
    }

    func updateUIView(_ mapView: MLNMapView, context: Context) {
        context.coordinator.trail = trail
        if mapView.style != nil {
            context.coordinator.updateTrail(in: mapView)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(trail) }

    class Coordinator: NSObject, MLNMapViewDelegate {
        var trail: Trail
        init(_ trail: Trail) { self.trail = trail }

        func mapView(_ mapView: MLNMapView, didFinishLoading style: MLNStyle) {
            let source = MLNShapeSource(identifier: "trail", shape: nil, options: nil)
            style.addSource(source)

            let layer = MLNLineStyleLayer(identifier: "trail-line", source: source)
            layer.lineColor = NSExpression(forConstantValue: difficultyColor(trail.displayValue))
            layer.lineWidth = NSExpression(forConstantValue: 4.0)
            layer.lineCap = NSExpression(forConstantValue: "round")
            layer.lineJoin = NSExpression(forConstantValue: "round")
            style.addLayer(layer)

            updateTrail(in: mapView)
        }

        func updateTrail(in mapView: MLNMapView) {
            guard let source = mapView.style?.source(withIdentifier: "trail") as? MLNShapeSource else { return }
            let coords = trail.locationCoordinates
            guard coords.count >= 2 else { return }
            source.shape = MLNPolyline(coordinates: coords, count: UInt(coords.count))

            let lats = coords.map(\.latitude), lngs = coords.map(\.longitude)
            guard let minLat = lats.min(), let maxLat = lats.max(),
                  let minLng = lngs.min(), let maxLng = lngs.max() else { return }
            mapView.setVisibleCoordinateBounds(
                MLNCoordinateBounds(
                    sw: CLLocationCoordinate2D(latitude: minLat, longitude: minLng),
                    ne: CLLocationCoordinate2D(latitude: maxLat, longitude: maxLng)
                ),
                edgePadding: UIEdgeInsets(top: 24, left: 24, bottom: 24, right: 24),
                animated: false
            )
        }

        private func difficultyColor(_ difficulty: TrailDifficulty) -> UIColor {
            switch difficulty {
            case .easy:         return .systemGreen
            case .intermediate: return .systemYellow
            case .hard:         return .systemRed
            case .extreme:      return .black
            case .unknown:      return .systemBlue
            }
        }
    }
}
