import SwiftUI

struct SettingsView: View {
    @State private var hapticEnabled = true
    @State private var autoStart = false
    @State private var selectedTheme = 0
    
    let locationManagerViewModel = LocationManager()
    
    let themes = ["Default", "Dark", "Colorful"]
    
    var body: some View {
        VStack(spacing: 10) {
            Text("Settings")
                .font(.headline)
                .foregroundColor(.gray)
            
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .foregroundColor(.blue)
                    Text("Haptics")
                        .font(.caption)
                    Spacer()
                    Toggle("", isOn: $hapticEnabled)
                        .scaleEffect(0.8)
                }
                
                HStack {
                    Image(systemName: "play.circle")
                        .foregroundColor(.green)
                    Text("Auto Start")
                        .font(.caption)
                    Spacer()
                    Toggle("", isOn: $autoStart)
                        .scaleEffect(0.8)
                }
                
                VStack {
                    HStack{
                        Image(systemName: "location")
                            .foregroundColor(.orange)
                        Button("Enable Location Permissions") {
                            locationManagerViewModel.requestLocationPermission()
                        }
                        .font(.caption)
                    }
                    Text("current location status is \(locationManagerViewModel.$authorizationStatus)")
                        .lineLimit(nil)  // Allow unlimited lines
                        .multilineTextAlignment(.center)  // or .leading, .trailing
                    Spacer()
                }
                
            }
            
        }
        .padding()
    }
}

#Preview {
    SettingsView()
}
