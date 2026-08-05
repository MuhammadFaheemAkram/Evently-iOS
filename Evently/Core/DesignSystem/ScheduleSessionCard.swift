//
//  ScheduleSessionCard.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Full agenda card with a time column, session details, and a bookmark toggle.
struct ScheduleSessionCard: View {
    let session: ScheduleSession
    let onToggleBookmark: () -> Void

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter
    }()

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Self.timeFormatter.string(from: session.startTime))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.Colors.accent)
                Text(Self.timeFormatter.string(from: session.endTime))
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }
            .frame(width: 72, alignment: .leading)

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(session.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.Colors.primaryText)
                Label(session.speakerName, systemImage: "person.wave.2")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }

            Spacer(minLength: 0)

            Button(action: onToggleBookmark) {
                Image(systemName: session.isBookmarked ? "bookmark.fill" : "bookmark")
                    .foregroundStyle(session.isBookmarked ? Theme.Colors.accent : Theme.Colors.tertiaryText)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(session.isBookmarked ? "Remove bookmark" : "Bookmark session")
        }
        .padding(Theme.Spacing.md)
        .eventlyCard()
    }
}

#Preview {
    VStack {
        ScheduleSessionCard(session: PreviewSamples.session) {}
        ScheduleSessionCard(
            session: ScheduleSession(
                id: "s2", eventId: "evt-1", title: "SwiftData Deep Dive",
                speakerName: "Priya Nair",
                startTime: .now, endTime: .now.addingTimeInterval(3600),
                isBookmarked: true
            )
        ) {}
    }
    .padding()
}
