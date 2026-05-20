import SwiftUI
import MapKit

struct RideMapView: UIViewRepresentable {
    let rideData: [RideData]
    
    func makeCoordinator() -> Coordinator {
        Coordinator(rideData: rideData)
    }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.mapType = .standard
        mapView.showsUserLocation = true
        mapView.userTrackingMode = .none

        // Configure map appearance
        mapView.pointOfInterestFilter = .excludingAll
        mapView.showsCompass = true
        mapView.showsScale = true

        return mapView
    }


    func updateUIView(_ mapView: MKMapView, context: Context) {
         context.coordinator.updateRideData(rideData, on: mapView)
    }

    class Coordinator: NSObject, MKMapViewDelegate {
        private var rideData: [RideData]
        private var polyline: MKPolyline?

        init(rideData: [RideData]) {
            self.rideData = rideData
        }

        func updateRideData(_ newRideData: [RideData], on mapView: MKMapView) {
            self.rideData = newRideData

            // Remove existing overlays
            if let polyline = polyline {
                mapView.removeOverlay(polyline)
            }
            mapView.removeAnnotations(mapView.annotations.filter { !($0 is MKUserLocation) })

            guard !rideData.isEmpty else { return }

            // Create coordinates from ride data
            let coordinates = rideData.map { data in
                CLLocationCoordinate2D(latitude: data.latitude, longitude: data.longitude)
            }

            // Create and add polyline
            let newPolyline = MKPolyline(coordinates: coordinates, count: coordinates.count)
            polyline = newPolyline
            mapView.addOverlay(newPolyline)

            // Add start and end markers
            if let startData = rideData.first {
                let startAnnotation = RidePointAnnotation(
                    coordinate: startData.coordinate,
                    title: "Start",
                    pointType: .start
                )
                mapView.addAnnotation(startAnnotation)
            }

            if let endData = rideData.last, rideData.count > 1 {
                let endAnnotation = RidePointAnnotation(
                    coordinate: endData.coordinate,
                    title: "End",
                    pointType: .end
                )
                mapView.addAnnotation(endAnnotation)
            }

            // Fit the map to show the entire route
            if coordinates.count > 1 {
                let region = regionThatFits(coordinates: coordinates)
                mapView.setRegion(region, animated: true)
            } else if let coordinate = coordinates.first {
                let region = MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                )
                mapView.setRegion(region, animated: true)
            }
        }

        private func regionThatFits(coordinates: [CLLocationCoordinate2D]) -> MKCoordinateRegion {
            guard !coordinates.isEmpty else {
                return MKCoordinateRegion()
            }

            var minLat = coordinates.first!.latitude
            var maxLat = coordinates.first!.latitude
            var minLon = coordinates.first!.longitude
            var maxLon = coordinates.first!.longitude

            for coordinate in coordinates {
                minLat = min(minLat, coordinate.latitude)
                maxLat = max(maxLat, coordinate.latitude)
                minLon = min(minLon, coordinate.longitude)
                maxLon = max(maxLon, coordinate.longitude)
            }

            let center = CLLocationCoordinate2D(
                latitude: (minLat + maxLat) / 2,
                longitude: (minLon + maxLon) / 2
            )

            let span = MKCoordinateSpan(
                latitudeDelta: (maxLat - minLat) * 1.3, // Add 30% padding
                longitudeDelta: (maxLon - minLon) * 1.3
            )

            return MKCoordinateRegion(center: center, span: span)
        }

        // MARK: - MKMapViewDelegate

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polyline = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = UIColor(red: 50/255, green: 214/255, blue: 24/255, alpha: 1) // neon green
                renderer.lineWidth = 5
                renderer.lineCap = .round
                renderer.lineJoin = .round
                return renderer
            }
            return MKOverlayRenderer()
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation {
                return nil
            }

            guard let rideAnnotation = annotation as? RidePointAnnotation else {
                return nil
            }

            let identifier = "RidePoint"
            var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)

            if annotationView == nil {
                annotationView = MKAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                annotationView?.canShowCallout = true
            } else {
                annotationView?.annotation = annotation
            }

            // Customize appearance based on point type
            switch rideAnnotation.pointType {
            case .start:
                annotationView?.image = createMarkerImage(
                    color: UIColor(red: 50/255, green: 214/255, blue: 24/255, alpha: 1), // neon green
                    text: "S"
                )
            case .end:
                annotationView?.image = createMarkerImage(
                    color: UIColor(red: 255/255, green: 49/255, blue: 49/255, alpha: 1), // neon red
                    text: "E"
                )
            }

            return annotationView
        }

        private func createMarkerImage(color: UIColor, text: String) -> UIImage {
            let size = CGSize(width: 30, height: 30)
            let renderer = UIGraphicsImageRenderer(size: size)

            return renderer.image { context in
                // Draw circle background
                color.setFill()
                let circle = CGRect(origin: .zero, size: size)
                context.cgContext.fillEllipse(in: circle)

                // Draw white border
                UIColor.white.setStroke()
                context.cgContext.setLineWidth(2)
                context.cgContext.strokeEllipse(in: circle)

                // Draw text
                let attributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.boldSystemFont(ofSize: 14),
                    .foregroundColor: UIColor.white
                ]

                let textSize = text.size(withAttributes: attributes)
                let textRect = CGRect(
                    x: (size.width - textSize.width) / 2,
                    y: (size.height - textSize.height) / 2,
                    width: textSize.width,
                    height: textSize.height
                )

                text.draw(in: textRect, withAttributes: attributes)
            }
        }
    }
}

class RidePointAnnotation: NSObject, MKAnnotation {
    let coordinate: CLLocationCoordinate2D
    let title: String?
    let pointType: RidePointType

    init(coordinate: CLLocationCoordinate2D, title: String?, pointType: RidePointType) {
        self.coordinate = coordinate
        self.title = title
        self.pointType = pointType
    }
}

enum RidePointType {
    case start
    case end
}

#Preview {
    RideMapView(rideData: [RideData.sample])
        .frame(height: 300)
}
