//
//  Theme.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Design tokens for the app: colours, spacing, corner radii, and shadows.
///
/// Every component reads from `Theme` rather than hard-coding values, so the
/// look of the app can change in one place and light/dark support comes for
/// free from the system semantic colours.
enum Theme {

    // MARK: - Colours

    enum Colors {
        /// Brand accent (also drives the asset-catalog `AccentColor`).
        static let accent = Color.accentColor

        static let background = Color(.systemBackground)
        static let secondaryBackground = Color(.secondarySystemBackground)
        static let groupedBackground = Color(.systemGroupedBackground)
        static let card = Color(.secondarySystemBackground)

        static let primaryText = Color(.label)
        static let secondaryText = Color(.secondaryLabel)
        static let tertiaryText = Color(.tertiaryLabel)

        static let separator = Color(.separator)
        static let success = Color.green
        static let warning = Color.orange
        static let destructive = Color.red
    }

    // MARK: - Spacing (4-pt grid)

    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    // MARK: - Corner radius

    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let pill: CGFloat = 999
    }

    // MARK: - Shadow

    enum Shadow {
        static let card = Color.black.opacity(0.08)
        static let cardRadius: CGFloat = 8
        static let cardYOffset: CGFloat = 4
    }
}

extension View {
    /// Standard card container styling used by list/grid cards.
    func eventlyCard() -> some View {
        self
            .background(Theme.Colors.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .shadow(
                color: Theme.Shadow.card,
                radius: Theme.Shadow.cardRadius,
                x: 0,
                y: Theme.Shadow.cardYOffset
            )
    }
}
