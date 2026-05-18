//
//  CardStyles.swift
//  mtb-rider
//
//  Created by Claude Code on 10/01/2026.
//

import SwiftUI

// MARK: - Standard Card Modifier
struct CardModifier: ViewModifier {
    let backgroundColor: Color
    let cornerRadius: CGFloat
    let shadowRadius: CGFloat

    init(
        backgroundColor: Color = AppColors.backgroundSecondary,
        cornerRadius: CGFloat = Spacing.radiusMedium,
        shadowRadius: CGFloat = Spacing.shadowRadius
    ) {
        self.backgroundColor = backgroundColor
        self.cornerRadius = cornerRadius
        self.shadowRadius = shadowRadius
    }

    func body(content: Content) -> some View {
        content
            .padding(Spacing.cardPadding)
            .background(backgroundColor)
            .cornerRadius(cornerRadius)
            .shadow(
                color: .black.opacity(Spacing.shadowOpacity),
                radius: shadowRadius,
                x: 0,
                y: Spacing.shadowY
            )
    }
}

// MARK: - View Extensions
extension View {
    func cardStyle(
        backgroundColor: Color = AppColors.backgroundPrimary,
        cornerRadius: CGFloat = Spacing.radiusMedium
    ) -> some View {
        self.modifier(CardModifier(
            backgroundColor: backgroundColor,
            cornerRadius: cornerRadius
        ))
    }
}
