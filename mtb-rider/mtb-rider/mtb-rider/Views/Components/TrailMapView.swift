import SwiftUI
import MapKit

struct TrailMapView: View {
    let trail: Trail
    
    var body: some View {
        Map(initialPosition: .rect(trail.mapRect)) {
            UserAnnotation()
            MapPolyline(coordinates: trail.locationCoordinates)
                .stroke(difficultyColor(for: trail.difficultyLevel), lineWidth: 4)
        }
        .mapStyle(.standard)
        .disabled(false)
    }
    
    private func difficultyColor(for difficulty: TrailDifficulty) -> Color {
        switch difficulty {
        case .beginner: return .green
        case .intermediate: return .blue
        case .advanced: return .red
        case .expert: return .black // Using black for expert to match typical ski/bike run colors, or purple/etc if defined differently elsewhere
        case .unknown: return .gray
        }
    }
}
