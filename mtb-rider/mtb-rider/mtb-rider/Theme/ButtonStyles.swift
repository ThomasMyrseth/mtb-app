//
//  ButtonStyles.swift
//  mtb-rider
//
//  Created by Claude Code on 10/01/2026.
//

import SwiftUI

// MARK: - Primary Button (Dark Green)
struct PrimaryButtonStyle: ButtonStyle {
    let isDestructive: Bool

    init(isDestructive: Bool = false) {
        self.isDestructive = isDestructive
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .fontWeight(.bold)
            .foregroundColor(.black) // Text should be black on neon colors for contrast
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.buttonPadding)
            .background(isDestructive ? AppColors.danger : AppColors.accentPrimary)
            .cornerRadius(Spacing.radiusMedium)
            .shadow(color: (isDestructive ? AppColors.danger : AppColors.accentPrimary).opacity(0.5), radius: 10, x: 0, y: 0) // Glow effect
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Secondary Button (Neon outline)
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .fontWeight(.semibold)
            .foregroundColor(AppColors.accentSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.buttonPadding)
            .background(Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: Spacing.radiusMedium)
                    .stroke(AppColors.accentSecondary, lineWidth: 2)
            )
            .shadow(color: AppColors.accentSecondary.opacity(0.3), radius: 5, x: 0, y: 0) // Subtle glow
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Warning Button (Yellow)
struct WarningButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .fontWeight(.bold)
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.buttonPadding)
            .background(AppColors.warning)
            .cornerRadius(Spacing.radiusMedium)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Button Style Extensions
extension View {
    func primaryStyle(isDestructive: Bool = false) -> some View {
        self.buttonStyle(PrimaryButtonStyle(isDestructive: isDestructive))
    }

    func secondaryStyle() -> some View {
        self.buttonStyle(SecondaryButtonStyle())
    }

    func warningStyle() -> some View {
        self.buttonStyle(WarningButtonStyle())
    }
}
