//
//  CategoryChip.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// A selectable pill used for the category row and filters.
///
/// Deliberately domain-agnostic (it takes a title and a selected flag, not an
/// `EventCategory`) so the design system stays decoupled from domain models.
struct CategoryChip: View {
    let title: String
    var systemImage: String?
    var isSelected: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.xs) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.caption)
                }
                Text(title)
                    .font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .foregroundStyle(isSelected ? Color.white : Theme.Colors.primaryText)
            .background(isSelected ? Theme.Colors.accent : Theme.Colors.secondaryBackground)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

#Preview {
    HStack {
        CategoryChip(title: "All", isSelected: true) {}
        CategoryChip(title: "Music", systemImage: "music.note") {}
        CategoryChip(title: "Design", systemImage: "paintbrush") {}
    }
    .padding()
}
