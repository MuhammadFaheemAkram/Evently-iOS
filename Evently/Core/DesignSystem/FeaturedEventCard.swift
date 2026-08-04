//
//  FeaturedEventCard.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Large hero card used in the Discover featured carousel.
///
/// The whole card opens the event (via `onOpen`); the heart is a separate button
/// (`onToggleSave`) that doesn't trigger navigation.
struct FeaturedEventCard: View {
    let event: Event
    let onOpen: () -> Void
    let onToggleSave: () -> Void

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            EventImage(url: event.bannerURL, category: event.category)
                .frame(height: 200)
                .frame(maxWidth: .infinity)
                .clipped()

            LinearGradient(
                colors: [.clear, .black.opacity(0.75)],
                startPoint: .center,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Badge(
                    text: event.category.displayName,
                    systemImage: event.category.iconSystemName,
                    tint: .white,
                    filled: false
                )
                Text(event.title)
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .lineLimit(2)
                Label(RelativeTime.dayAndTime(event.startTime), systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.9))
                Label(event.location.displayLabel, systemImage: event.location.isOnline ? "wifi" : "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding(Theme.Spacing.lg)
        }
        .frame(height: 200)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .overlay(alignment: .topTrailing) {
            SaveButton(isSaved: event.isSaved, action: onToggleSave)
                .padding(Theme.Spacing.sm)
        }
        .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .onTapGesture(perform: onOpen)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Featured: \(event.title)")
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    FeaturedEventCard(event: PreviewSamples.event, onOpen: {}, onToggleSave: {})
        .padding()
}
