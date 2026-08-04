//
//  EButton.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// The app's primary button component.
///
/// Exposing a small set of `Style` cases (instead of styling buttons ad hoc)
/// keeps calls-to-action visually consistent and supports a loading state for
/// async work like submitting an RSVP.
struct EButton: View {
    enum Style {
        case primary
        case secondary
        case destructive
    }

    let title: String
    var systemImage: String?
    var style: Style = .primary
    var isLoading: Bool = false
    var isEnabled: Bool = true
    let action: () -> Void

    init(
        _ title: String,
        systemImage: String? = nil,
        style: Style = .primary,
        isLoading: Bool = false,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.style = style
        self.isLoading = isLoading
        self.isEnabled = isEnabled
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.sm) {
                if isLoading {
                    ProgressView()
                        .tint(foreground)
                } else if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.md)
            .foregroundStyle(foreground)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled || isLoading)
        .opacity(isEnabled ? 1 : 0.5)
    }

    private var background: Color {
        switch style {
        case .primary: return Theme.Colors.accent
        case .secondary: return Theme.Colors.secondaryBackground
        case .destructive: return Theme.Colors.destructive
        }
    }

    private var foreground: Color {
        switch style {
        case .primary, .destructive: return .white
        case .secondary: return Theme.Colors.primaryText
        }
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        EButton("RSVP now", systemImage: "checkmark.circle.fill") {}
        EButton("Save event", systemImage: "heart", style: .secondary) {}
        EButton("Cancel RSVP", style: .destructive) {}
        EButton("Submitting…", isLoading: true) {}
        EButton("Disabled", isEnabled: false) {}
    }
    .padding()
}
