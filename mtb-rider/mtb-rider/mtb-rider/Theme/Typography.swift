//
//  Typography.swift
//  mtb-rider
//
//  Created by Claude Code on 10/01/2026.
//

import SwiftUI

struct Typography {
    // MARK: - Display Sizes (Large UI elements)
    static let displayLarge = Font.system(size: 80, weight: .bold)    // Login screen icons
    static let displayMedium = Font.system(size: 60, weight: .bold)   // Record button
    static let displaySmall = Font.system(size: 48, weight: .bold)    // Profile stats

    // MARK: - Heading Sizes
    static let title = Font.title                          // Standard title
    static let title2 = Font.title2                        // Section headers
    static let title3 = Font.title3                        // Subsection headers
    static let largeTitle = Font.largeTitle                // Large cards

    // MARK: - Body Sizes
    static let headline = Font.headline                    // Emphasis text
    static let body = Font.body                            // Standard text
    static let subheadline = Font.subheadline              // Supporting text
    static let callout = Font.callout                      // Secondary info

    // MARK: - Small Sizes
    static let caption = Font.caption                      // Labels
    static let caption2 = Font.caption2                    // Micro labels

    // MARK: - Icon Sizes
    static let iconLarge: CGFloat = 32
    static let iconMedium: CGFloat = 28
    static let iconRegular: CGFloat = 24
    static let iconSmall: CGFloat = 20
}
