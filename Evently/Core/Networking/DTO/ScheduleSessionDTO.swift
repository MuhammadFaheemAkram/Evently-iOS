//
//  ScheduleSessionDTO.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Wire representation of a schedule/agenda session.
struct ScheduleSessionDTO: Codable, Sendable, Equatable {
    let id: String
    let eventId: String
    let title: String
    let speakerName: String
    let startTime: Date
    let endTime: Date
}
