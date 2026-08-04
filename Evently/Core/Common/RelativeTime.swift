//
//  RelativeTime.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Formatting helpers for dates shown in the UI.
///
/// Centralising these keeps event cards, tickets, and schedule rows visually
/// consistent and makes formatting testable against a fixed reference date.
enum RelativeTime {
    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter
    }()

    private static let dayTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE, d MMM · h:mm a"
        return formatter
    }()

    /// e.g. "in 2 hours", "3 days ago".
    static func relative(_ date: Date, to reference: Date) -> String {
        relativeFormatter.localizedString(for: date, relativeTo: reference)
    }

    /// e.g. "Wed, 5 Aug · 6:30 PM".
    static func dayAndTime(_ date: Date) -> String {
        dayTimeFormatter.string(from: date)
    }
}
