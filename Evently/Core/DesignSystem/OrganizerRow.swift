//
//  OrganizerRow.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Compact organizer preview used on Event Detail (and reused on the organizer
/// screen in Phase 6). Tappable to open the organizer profile.
struct OrganizerRow: View {
    let organizer: Organizer
    var onOpen: (() -> Void)?

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            AsyncImage(url: organizer.avatarURL) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    Circle()
                        .fill(Theme.Colors.accent.opacity(0.2))
                        .overlay(Image(systemName: "building.2").foregroundStyle(Theme.Colors.accent))
                }
            }
            .frame(width: 48, height: 48)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text("Organized by")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
                Text(organizer.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.Colors.primaryText)
            }

            Spacer(minLength: 0)

            if onOpen != nil {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.Colors.tertiaryText)
            }
        }
        .padding(Theme.Spacing.md)
        .eventlyCard()
        .contentShape(Rectangle())
        .onTapGesture { onOpen?() }
    }
}

#Preview {
    OrganizerRow(organizer: PreviewSamples.organizer, onOpen: {})
        .padding()
}
