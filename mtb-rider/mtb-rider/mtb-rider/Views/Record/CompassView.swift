import SwiftUI
import CoreLocation

struct CompassView: View {
    @EnvironmentObject var newLocationManager: NewLocationManager
    var size: CGFloat = 80
    
    var body: some View {
        ZStack {
            // Background / Outer Ring
            Circle()
                .fill(AppColors.backgroundTertiary)
                .frame(width: size, height: size)
                .overlay(
                    Circle()
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
            
            // Cardinal Marks (N, E, S, W)
            CompassDial(size: size)
            
            // Spinning Needle
            CompassNeedle()
                .frame(width: size * 0.12, height: size * 0.7)
                .rotationEffect(Angle(degrees: -(newLocationManager.currentHeading?.magneticHeading ?? 0)))
                .animation(.spring(response: 0.3, dampingFraction: 0.6, blendDuration: 0), value: newLocationManager.currentHeading?.magneticHeading)
        }
    }
}

struct CompassDial: View {
    let size: CGFloat
    
    var body: some View {
        ZStack {
            ForEach(["N", "E", "S", "W"], id: \.self) { direction in
                VStack {
                    Text(direction)
                        .font(.system(size: size * 0.14, weight: .bold, design: .monospaced))
                        .foregroundColor(direction == "N" ? AppColors.danger : .secondary)
                        .padding(.top, size * 0.04)
                    Spacer()
                }
                .frame(width: size, height: size)
                .rotationEffect(Angle(degrees: rotationFor(direction)))
            }
            
            // Tick marks
            ForEach(0..<12) { tick in
                VStack {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.3))
                        .frame(width: 1.5, height: size * 0.05)
                    Spacer()
                }
                .frame(width: size, height: size)
                .rotationEffect(Angle(degrees: Double(tick) * 30))
            }
        }
        .frame(width: size, height: size)
    }
    
    private func rotationFor(_ direction: String) -> Double {
        switch direction {
        case "N": return 0
        case "E": return 90
        case "S": return 180
        case "W": return 270
        default: return 0
        }
    }
}

struct CompassNeedle: View {
    var body: some View {
        VStack(spacing: 0) {
            // North (Red)
            CompassNeedleHalf(color: AppColors.danger)
            
            // South (White/Light)
            CompassNeedleHalf(color: .white)
                .rotationEffect(.degrees(180))
        }
    }
}

struct CompassNeedleHalf: View {
    let color: Color
    
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                let width = geometry.size.width
                let height = geometry.size.height
                
                path.move(to: CGPoint(x: width / 2, y: 0))
                path.addLine(to: CGPoint(x: width, y: height))
                path.addLine(to: CGPoint(x: 0, y: height))
                path.closeSubpath()
            }
            .fill(color)
        }
        .shadow(color: .black.opacity(0.1), radius: 1, x: 0, y: 1)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        CompassView(size: 150)
            .environmentObject(NewLocationManager.shared)
    }
}
