//
//  MaintenanceStore.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData maintenance operations for Settings: clearing transient cache and
/// wiping the store for a demo reset.
@MainActor
final class MaintenanceStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Remove transient/cached data (recent searches and schedule sessions),
    /// leaving saved events, tickets, and the profile intact.
    func clearCache() throws {
        try context.delete(model: RecentSearchEntity.self)
        try context.delete(model: ScheduleSessionEntity.self)
        try save()
    }

    /// Wipe every entity. Phase 9A: at logout and at every login, so one
    /// user's events, tickets and profile never show to the next.
    func deleteAll() throws {
        try context.delete(model: TicketEntity.self)
        try context.delete(model: ScheduleSessionEntity.self)
        try context.delete(model: RecentSearchEntity.self)
        try context.delete(model: UserProfileEntity.self)

        // Events and organizers are related, so a bulk `delete(model:)` can fail
        // to tear the relationship down — delete instances individually.
        for event in try context.fetch(FetchDescriptor<EventEntity>()) {
            context.delete(event)
        }
        for organizer in try context.fetch(FetchDescriptor<OrganizerEntity>()) {
            context.delete(organizer)
        }
        try save()
    }

    private func save() throws {
        if context.hasChanges { try context.save() }
    }
}
