//
//  Spacing.swift
//  mtb-rider
//
//  Created by Claude Code on 10/01/2026.
//

import SwiftUI

struct Spacing {
    // MARK: - Base 8pt Grid System
    static let xxs: CGFloat = 2    // Tight spacing, icon gaps
    static let xs: CGFloat = 4     // Minimal spacing
    static let sm: CGFloat = 8     // Small gaps, inline elements
    static let md: CGFloat = 12    // Standard element spacing
    static let lg: CGFloat = 16    // Section spacing
    static let xl: CGFloat = 20    // Major section breaks
    static let xxl: CGFloat = 24   // Large section breaks
    static let xxxl: CGFloat = 30  // Hero spacing

    // MARK: - Component-Specific Spacing
    static let cardPadding: CGFloat = 16
    static let cardSpacing: CGFloat = 12
    static let buttonPadding: CGFloat = 16
    static let iconSpacing: CGFloat = 8

    // MARK: - Corner Radius
    static let radiusSmall: CGFloat = 12
    static let radiusMedium: CGFloat = 18
    static let radiusLarge: CGFloat = 24
    static let radiusXLarge: CGFloat = 32
    static let radiusPill: CGFloat = 999

    // MARK: - Shadow
    static let shadowRadius: CGFloat = 12
    static let shadowOpacity: Double = 0.12
    static let shadowY: CGFloat = 4
}
