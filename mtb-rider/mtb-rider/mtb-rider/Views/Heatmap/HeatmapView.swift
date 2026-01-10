import SwiftUI
import MapKit

/// HeatmapView displays a performance-optimized map with clustering for hundreds of trails
/// All rendering logic is handled by the MapView component with zoom-aware optimizations
struct HeatmapView: View {
    var body: some View {
        MapView()
    }
}

#Preview {
    HeatmapView()
}
