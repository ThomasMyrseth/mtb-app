import SwiftUI
import MapKit

struct TrailMapView: View {
    let trail: Trail
    
    var body: some View {
        Map(initialPosition: .rect(trail.mapRect)) {
            UserAnnotation()
            MapPolyline(coordinates: trail.locationCoordinates)
                .stroke(difficultyColor(for: trail.displayValue), lineWidth: 4)
        }
        .mapStyle(.standard)
        .disabled(false)
    }
    
    private func difficultyColor(for difficulty: TrailDifficulty) -> Color {
        switch difficulty {
            case .easy: return .green
            case .intermediate: return .yellow
            case .hard: return .red
            case .extreme: return .black
            case .unknown: return .gray
        }
    }
}
