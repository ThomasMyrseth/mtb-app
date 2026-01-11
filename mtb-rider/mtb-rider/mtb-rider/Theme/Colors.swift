//
//  Colors.swift
//  mtb-rider
//
//  Created by Claude Code on 10/01/2026.
//

import SwiftUI

struct AppColors {
    // MARK: - Primary Brand Colors
    static let accentPrimary = Color(hex: "0D4715")      // Dark forest green
    static let accentSecondary = Color(hex: "B17F59")    // Warm tan/brown

    // Dark mode variants for better contrast
    static let accentPrimaryDark = Color(hex: "15662A")  // Lighter green for dark mode
    static let accentSecondaryDark = Color(hex: "D4A574") // Lighter tan for dark mode

    // MARK: - Functional Colors (Preserved)
    static let danger = Color.red              // Slow speed, errors, delete actions
    static let warning = Color.yellow          // Medium speed, caution states
    static let success = Color.green           // Fast speed, completion states

    // MARK: - Trail Difficulty Colors (Preserved System)
    static let difficultyBeginner = Color.green
    static let difficultyIntermediate = Color.blue      // Keep blue for functional meaning
    static let difficultyAdvanced = Color.orange
    static let difficultyExpert = Color.red
    static let difficultyUnknown = Color.gray

    // MARK: - Medal Colors (Preserved)
    static let medal1st = Color.yellow
    static let medal2nd = Color.gray
    static let medal3rd = Color.orange

    // MARK: - UI Element Colors
    #if canImport(UIKit)
    static let backgroundPrimary = Color(uiColor: .systemBackground)
    static let backgroundSecondary = Color(uiColor: .secondarySystemBackground)
    static let backgroundTertiary = Color(uiColor: .systemGray6)
    #else
    static let backgroundPrimary = Color(.white)
    static let backgroundSecondary = Color(.gray).opacity(0.1)
    static let backgroundTertiary = Color(.gray).opacity(0.2)
    #endif

    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary

    // MARK: - Speed Gradient (Preserved for functional meaning)
    static let speedSlow = Color.red
    static let speedMedium = Color.yellow
    static let speedFast = Color.green

    // MARK: - Icon Colors (Semantic naming for consistency)
    static let iconClock = Color(hex: "B17F59")         // Tan - time-related
    static let iconLocation = Color.green               // Green - location/map
    static let iconSpeed = Color(hex: "0D4715")         // Dark green - speed/performance
    static let iconDistance = Color(hex: "B17F59")      // Tan - distance metrics
    static let iconDefault = Color(hex: "0D4715")       // Dark green - general icons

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
