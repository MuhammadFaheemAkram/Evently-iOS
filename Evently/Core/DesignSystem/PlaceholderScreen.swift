//
//  PlaceholderScreen.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Temporary scaffold used by feature screens in Phase 1.
///
/// Each feature ships a real screen in a later phase; until then this presents
/// a consistent, on-brand placeholder so the navigation shell is fully
/// walkable. It is intentionally part of the design system so it can be removed
/// in one place once every feature is built.
struct PlaceholderScreen<Actions: View>: View {
    let title: String
    let systemImage: String
    var message: String
    @ViewBuilder var actions: () -> Actions

    init(
        title: String,
        systemImage: String,
        message: String,
        @ViewBuilder actions: @escaping () -> Actions = { EmptyView() }
    ) {
        self.title = title
        self.systemImage = systemImage
        self.message = message
        self.actions = actions
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Image(systemName: systemImage)
                .font(.system(size: 48))
                .foregroundStyle(Theme.Colors.accent)
            Text(title)
                .font(.title2.bold())
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.Colors.secondaryText)
                .padding(.horizontal, Theme.Spacing.xl)
            VStack(spacing: Theme.Spacing.md) {
                actions()
            }
            .padding(.top, Theme.Spacing.sm)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.Colors.background)
    }
}

#Preview {
    PlaceholderScreen(
        title: "Discover",
        systemImage: "sparkles",
        message: "Featured and upcoming events will live here."
    ) {
        EButton("Do something") {}
    }
}
