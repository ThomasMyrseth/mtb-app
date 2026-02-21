//
//  OnboardingView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 18/11/2025.
//

import SwiftUI

struct OnboardingView: View {
    var callback: (Bool) -> Void
    @State private var showTitle = false
    @State private var showSubtitle = false
    @State private var showButton = false
    @State private var navigateToSignUp = false
    @AppStorage("unitSystem") private var unitSystem: String = UnitSystem.metric.rawValue

    var body: some View {
        NavigationStack {
            ZStack {
                // Gradient background
                LinearGradient(
                    gradient: Gradient(colors: [
                        AppColors.accentPrimary.opacity(0.8),
                        AppColors.accentSecondary.opacity(0.6)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 40) {
                    Spacer()

                    // Animated content
                    VStack(spacing: Spacing.xl) {
                        // Main title with animation
                        Text("MTB")
                            .font(.system(size: 72, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .opacity(showTitle ? 1 : 0)
                            .offset(x: showTitle ? 0 : -50)
                            .animation(.spring(response: 0.8, dampingFraction: 0.6, blendDuration: 0), value: showTitle)

                        Text("SINGLE")
                            .font(.system(size: 72, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .opacity(showTitle ? 1 : 0)
                            .offset(x: showTitle ? 0 : 50)
                            .animation(.spring(response: 0.8, dampingFraction: 0.6, blendDuration: 0).delay(0.2), value: showTitle)
                        Text("TRACK")
                            .font(.system(size: 72, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .opacity(showTitle ? 1 : 0)
                            .offset(x: showTitle ? 0 : 50)
                            .animation(.spring(response: 0.8, dampingFraction: 0.6, blendDuration: 0).delay(0.2), value: showTitle)

                        // Subtitle with animation
                        Text("Discover. Track. Progress.")
                            .font(.title2)
                            .fontWeight(.medium)
                            .foregroundColor(.white.opacity(0.9))
                            .opacity(showSubtitle ? 1 : 0)
                            .offset(y: showSubtitle ? 0 : 20)
                            .animation(.easeOut(duration: 0.6).delay(0.8), value: showSubtitle)
                    }

                    Spacer()

                    VStack(spacing: Spacing.md) {
                        Picker(selection: $unitSystem, label: Text("Unit System")) {
                            Text("Metric (km, m)").tag(UnitSystem.metric.rawValue)
                            Text("Imperial (mi, ft)").tag(UnitSystem.imperial.rawValue)
                        }
                        .pickerStyle(.segmented)
                        .background(Color.white.opacity(0.2))
                        .cornerRadius(8)
                        .padding(.horizontal, 40)
                        
                        Button(action: {
                            navigateToSignUp = true;
                            callback(true);
                        }) {
                            Text("Let's Get Started")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(AppColors.accentPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(Color.white)
                                .cornerRadius(Spacing.radiusLarge)
                                .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                        }
                        .padding(.horizontal, 40)
                    }
                    .opacity(showButton ? 1 : 0)
                    .offset(y: showButton ? 0 : 30)
                    .animation(.easeOut(duration: 0.6).delay(1.2), value: showButton)

                    Spacer()
                        .frame(height: 60)
                }
            }
            .onAppear {
                showTitle = true
                showSubtitle = true
                showButton = true
            }
        }
    }
}
