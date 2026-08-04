//
//  ScheduleSessionEntity.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData persistence model for an agenda session.
@Model
final class ScheduleSessionEntity {
    @Attribute(.unique) var id: String
    var eventId: String
    var title: String
    var speakerName: String
    var startTime: Date
    var endTime: Date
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
