//
//  LoadingView.swift
//  mtb-rider
//
//  Created by Claude Code on 10/01/2026.
//

import SwiftUI

struct LoadingView: View {
    @State private var isAnimating = false

    var body: some View {
        ZStack {
            // Background with brand colors gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    AppColors.accentPrimary,
                    AppColors.accentPrimaryDark
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 30) {
                // App icon or logo
                Image(systemName: "bicycle")
                    .font(.system(size: 80, weight: .bold))
                    .foregroundColor(.white)
                    .scaleEffect(isAnimating ? 1.1 : 1.0)
                    .animation(
                        Animation.easeInOut(duration: 1.0)
                            .repeatForever(autoreverses: true),
                        value: isAnimating
                    )

                Text("SINGLETRACK")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.white)

                // Loading indicator
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.5)
                    .padding(.top, 20)
            }
        }
        .onAppear {
            isAnimating = true
        }
    }
}

#Preview {
    LoadingView()
}
