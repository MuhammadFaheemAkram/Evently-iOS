//
//  SessionRow.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Compact agenda row used in the Event Detail schedule preview. The full
/// schedule screen (with bookmarking) arrives in Phase 5.
struct SessionRow: View {
    let session: ScheduleSession

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter
    }()

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Self.timeFormatter.string(from: session.startTime))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.Colors.accent)
            }
            .frame(width: 64, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text(session.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.Colors.primaryText)
                    .lineLimit(2)
                Text(session.speakerName)
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }

            Spacer(minLength: 0)

            if session.isBookmarked {
                Image(systemName: "bookmark.fill")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.accent)
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
    }
}

#Preview {
    SessionRow(session: PreviewSamples.session)
        .padding()
}
