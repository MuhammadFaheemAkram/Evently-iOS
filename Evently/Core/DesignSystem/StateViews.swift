//
//  StateViews.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Reusable loading indicator with an optional caption.
///
/// Every async surface in the app models loading / success / empty / error
/// explicitly (see `00-CONVENTIONS.md` §3.7); these three views are the shared
/// building blocks for the non-success states.
struct LoadingView: View {
    var message: String = "Loading…"

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            ProgressView()
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.Colors.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// Error state with a message and an optional retry action.
struct ErrorView: View {
    let message: String
    var systemImage: String = "exclamationmark.triangle"
    var retry: (() -> Void)?

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Image(systemName: systemImage)
                .font(.system(size: 40))
                .foregroundStyle(Theme.Colors.warning)
            Text(message)
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.Colors.secondaryText)
            if let retry {
                EButton("Try again", systemImage: "arrow.clockwise", style: .secondary, action: retry)
                    .fixedSize()
            }
        }
        .padding(Theme.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Empty state with an icon, title, optional message, and optional action.
struct EmptyStateView: View {
    let title: String
    var message: String?
    var systemImage: String = "tray"
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            Image(systemName: systemImage)
                .font(.system(size: 44))
                .foregroundStyle(Theme.Colors.tertiaryText)
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
            if let message {
                Text(message)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }
            if let actionTitle, let action {
                EButton(actionTitle, style: .secondary, action: action)
                    .fixedSize()
                    .padding(.top, Theme.Spacing.sm)
            }
        }
        .padding(Theme.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview("Loading") { LoadingView() }
#Preview("Error") { ErrorView(message: "Something went wrong while loading.") {} }
#Preview("Empty") {
    EmptyStateView(
        title: "No saved events",
        message: "Events you save will appear here for offline access.",
        systemImage: "heart"
    )
}
