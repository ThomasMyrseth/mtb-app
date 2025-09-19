import SwiftUI

struct SettingsView: View {
    @State private var hapticEnabled = true
    @State private var autoStart = false
    @State private var selectedTheme = 0
    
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
                
                HStack {
                    Image(systemName: "paintbrush")
                        .foregroundColor(.purple)
                    Text("Theme")
                        .font(.caption)
                    Spacer()
                    Picker("Theme", selection: $selectedTheme) {
                        ForEach(0..<themes.count, id: \.self) { index in
                            Text(themes[index])
                                .font(.caption2)
                        }
                    }
                    .frame(width: 80)
                }
            }
            
            Button("Reset All") {
                hapticEnabled = true
                autoStart = false
                selectedTheme = 0
            }
            .font(.caption)
            .foregroundColor(.red)
            .padding(.top, 8)
        }
        .padding()
    }
}

#Preview {
    SettingsView()
}
