//
//  ScheduleSession.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// A single agenda item within an event's schedule. `isBookmarked` is per-user
/// state toggled from the schedule screen.
struct ScheduleSession: Identifiable, Sendable, Equatable, Hashable {
    let id: String
    let eventId: String
    let title: String
    let speakerName: String
    let startTime: Date
    let endTime: Date
    var isBookmarked: Bool

    init(
        id: String,
        eventId: String,
        title: String,
        speakerName: String,
        startTime: Date,
        endTime: Date,
        isBookmarked: Bool = false
    ) {
        self.id = id
        self.eventId = eventId
        self.title = title
        self.speakerName = speakerName
        self.startTime = startTime
        self.endTime = endTime
        self.isBookmarked = isBookmarked
    }
}
