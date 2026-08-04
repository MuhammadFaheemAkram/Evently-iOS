//
//  ScheduleStore.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData access for schedule/agenda sessions.
@MainActor
final class ScheduleStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func sessions(forEvent eventId: String) throws -> [ScheduleSessionEntity] {
        let descriptor = FetchDescriptor<ScheduleSessionEntity>(
            predicate: #Predicate { $0.eventId == eventId },
            sortBy: [SortDescriptor(\.startTime, order: .forward)]
        )
        return try context.fetch(descriptor)
    }

    func session(id: String) throws -> ScheduleSessionEntity? {
        let descriptor = FetchDescriptor<ScheduleSessionEntity>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }

    func findOrCreateSession(id: String) throws -> ScheduleSessionEntity {
        if let existing = try session(id: id) { return existing }
        let session = ScheduleSessionEntity(
            id: id,
            eventId: "",
            title: "",
            speakerName: "",
            startTime: .distantPast,
            endTime: .distantPast
        )
        context.insert(session)
        return session
    }

    func save() throws {
        if context.hasChanges { try context.save() }
    }
}
