//
//  Badge.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Small pill used for category / price / online labels.
struct Badge: View {
    let text: String
    var systemImage: String?
    var tint: Color = Theme.Colors.accent
    var filled: Bool = false

    var body: some View {
        HStack(spacing: 3) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(text)
        }
        .font(.caption2.weight(.semibold))
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, Theme.Spacing.xs)
        .foregroundStyle(filled ? Color.white : tint)
        .background(filled ? tint : tint.opacity(0.15))
        .clipShape(Capsule())
    }
}

/// Circular save (favorite) button used across cards and detail.
struct SaveButton: View {
    let isSaved: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isSaved ? "heart.fill" : "heart")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isSaved ? Theme.Colors.destructive : Theme.Colors.primaryText)
                .padding(Theme.Spacing.sm)
                .background(.ultraThinMaterial, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSaved ? "Remove from saved" : "Save event")
    }
}

#Preview {
    HStack {
        Badge(text: "Technology", systemImage: "cpu", tint: .blue)
        Badge(text: "Free", tint: .green, filled: true)
        Badge(text: "Online", systemImage: "wifi", tint: .teal)
        SaveButton(isSaved: true) {}
    }
    .padding()
}
