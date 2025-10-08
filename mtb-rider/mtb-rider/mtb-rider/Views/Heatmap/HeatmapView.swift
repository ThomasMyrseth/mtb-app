import SwiftUI
import MapKit

struct HeatmapView: View {
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
    )
    @State private var trails: [Trail] = []
    @State private var isLoading = false

    var body: some View {
        MapView()
    }
}

#Preview {
    HeatmapView()
}
