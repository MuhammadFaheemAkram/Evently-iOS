//
//  EventCard.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Compact event row used in the Discover upcoming list, Saved, and Search.
struct EventCard: View {
    let event: Event
    let onOpen: () -> Void
    let onToggleSave: () -> Void

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            EventImage(url: event.bannerURL, category: event.category)
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(event.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.Colors.primaryText)
                    .lineLimit(2)

                Label(RelativeTime.dayAndTime(event.startTime), systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .lineLimit(1)

                Label(event.location.displayLabel, systemImage: event.location.isOnline ? "wifi" : "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .lineLimit(1)

                HStack(spacing: Theme.Spacing.xs) {
                    Badge(text: event.category.displayName, tint: event.category.color)
                    Badge(
                        text: event.priceType.displayName,
                        tint: event.priceType == .free ? Theme.Colors.success : Theme.Colors.accent
                    )
                }
                .padding(.top, 2)
            }

            Spacer(minLength: 0)

            SaveButton(isSaved: event.isSaved, action: onToggleSave)
        }
        .padding(Theme.Spacing.md)
        .eventlyCard()
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(event.title)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.md) {
        EventCard(event: PreviewSamples.event, onOpen: {}, onToggleSave: {})
        EventCard(event: PreviewSamples.onlineEvent, onOpen: {}, onToggleSave: {})
    }
    .padding()
}
