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
        NavigationView {
            ZStack {
                Map(coordinateRegion: $region, annotationItems: trails) { trail in
                    MapAnnotation(coordinate: trail.locationCoordinates.first ?? CLLocationCoordinate2D()) {
                        TrailMarker(trail: trail)
                    }
                }
                .ignoresSafeArea()

                VStack {
                    Spacer()

                    // Controls
                    HStack {
                        Button("My Location") {
                            centerOnUserLocation()
                        }
                        .buttonStyle(.borderedProminent)

                        Spacer()

                        Button("Refresh") {
                            loadTrails()
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding()
                }

                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.3))
                }
            }
            .navigationTitle("Heatmap")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                loadTrails()
            }
        }
    }

    private func centerOnUserLocation() {
        // Center map on user's current location
        if let location = NewLocationManager.shared.currentLocation {
            region.center = location.coordinate
        }
    }

    private func loadTrails() {
        isLoading = true
        // Placeholder implementation
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            isLoading = false
            // Load sample trails
            trails = []
        }
    }
}

struct TrailMarker: View {
    let trail: Trail

    var body: some View {
        VStack {
            Circle()
                .fill(difficultyColor)
                .frame(width: 12, height: 12)

            Text(trail.name)
                .font(.caption)
                .padding(4)
                .background(Color.white)
                .cornerRadius(4)
                .shadow(radius: 2)
        }
    }

    private var difficultyColor: Color {
        switch trail.difficultyLevel {
        case .beginner: return .green
        case .intermediate: return .blue
        case .advanced: return .red
        case .expert: return .black
        case .unknown: return .gray
        }
    }
}

#Preview {
    HeatmapView()
}
