//
//  Colors.swift
//  mtb-rider
//
//  Created by Claude Code on 10/01/2026.
//

import SwiftUI

struct AppColors {
    // MARK: - Neon Palette
    static let neonGreen = Color(hex: "32D618")
    static let neonBlue = Color(hex: "00E6E6")
    static let neonPink = Color(hex: "FF00FF")
    static let neonOrange = Color(hex: "FF5F1F")

    // MARK: - Primary Brand Colors
    static let accentPrimary = neonGreen      // Electric Green
    static let accentSecondary = neonOrange    // Neon Orange

    // Dark mode variants (keeping them bright for glow effect)
    static let accentPrimaryDark = neonGreen
    static let accentSecondaryDark = neonOrange

    // MARK: - Functional Colors
    static let danger = Color(hex: "FF3131")              // Neon Red
    static let warning = Color(hex: "FFF01F")          // Neon Yellow
    static let success = neonGreen           // Neon Green

    // MARK: - Trail Difficulty Colors
    static let difficultyBeginner = neonGreen
    static let difficultyIntermediate = neonBlue
    static let difficultyAdvanced = neonOrange
    static let difficultyExpert = danger
    static let difficultyUnknown = Color.gray

    // MARK: - Medal Colors
    static let medal1st = Color(hex: "FFD700") // Gold
    static let medal2nd = Color(hex: "C0C0C0") // Silver
    static let medal3rd = Color(hex: "CD7F32") // Bronze

    // MARK: - UI Element Colors
    static let backgroundPrimary = Color(UIColor { traitCollection in
        return traitCollection.userInterfaceStyle == .dark ? .black : .systemBackground
    })
    
    static let backgroundSecondary = Color(UIColor { traitCollection in
        // Dark Mode: Very Dark Gray (almost black) | Light Mode: Very Light Gray/White
        return traitCollection.userInterfaceStyle == .dark ? UIColor(white: 0.07, alpha: 1.0) : .secondarySystemBackground
    })
    
    static let backgroundTertiary = Color(UIColor { traitCollection in
        // Dark Mode: Darker Gray | Light Mode: System Gray 6
        return traitCollection.userInterfaceStyle == .dark ? UIColor(white: 0.12, alpha: 1.0) : .systemGray6
    })

    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary

    // MARK: - Speed Gradient
    static let speedSlow = danger
    static let speedMedium = warning
    static let speedFast = neonGreen

    // MARK: - Icon Colors
    static let iconClock = neonBlue         // Cyan
    static let iconLocation = neonOrange    // Orange
    static let iconSpeed = neonGreen        // Green
    static let iconDistance = neonPink      // Pink
    static let iconDefault = neonGreen

    // MARK: - Helper method for adaptive colors
    static func adaptivePrimary(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? accentPrimaryDark : accentPrimary
    }

    static func adaptiveSecondary(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? accentSecondaryDark : accentSecondary
    }
}

// MARK: - Hex Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
