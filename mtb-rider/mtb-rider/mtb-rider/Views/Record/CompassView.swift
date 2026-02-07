import SwiftUI
import CoreLocation

struct CompassView: View {
    @EnvironmentObject var newLocationManager: NewLocationManager
    
    var body: some View {
        ZStack {
            // Background collection circle
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 50, height: 50)
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
            
            // Compass Rose / North Indicator
            Image(systemName: "safari.fill")
                .resizable()
                .foregroundStyle(.white, .gray)
                .frame(width: 40, height: 40)
                .rotationEffect(Angle(degrees: -(newLocationManager.currentHeading?.magneticHeading ?? 0)))
                .animation(.easeInOut(duration: 0.2), value: newLocationManager.currentHeading?.magneticHeading)
        }
    }
}

#Preview {
    ZStack {
        Color.black
        CompassView()
            .environmentObject(NewLocationManager.shared)
    }
}
