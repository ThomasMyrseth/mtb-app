//
//  statCard.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 01/10/2025.
//

import SwiftUI

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    var iconColor: Color = AppColors.accentPrimary

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 22))
                .foregroundColor(iconColor)
                .frame(width: 44, height: 44)
                .background(iconColor.opacity(0.12))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(value)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.backgroundSecondary)
        .cornerRadius(Spacing.radiusLarge)
        .shadow(color: .black.opacity(Spacing.shadowOpacity), radius: Spacing.shadowRadius, x: 0, y: Spacing.shadowY)
    }
}
