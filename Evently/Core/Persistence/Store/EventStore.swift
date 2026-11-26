//
//  EventStore.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData access for events and their organizers.
///
/// Stores are the low-level persistence seam: they perform fetches, inserts,
/// and deletes over the `ModelContext` and return **entities**. Mapping to the
/// domain and coordinating with services is the repository's job. `@MainActor`
/// because it uses the container's main context.
@MainActor
final class EventStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Organizers

    func organizer(id: String) throws -> OrganizerEntity? {
        let descriptor = FetchDescriptor<OrganizerEntity>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }

    /// Find an organizer by id or insert a new empty one to attach to.
    func findOrCreateOrganizer(id: String) throws -> OrganizerEntity {
        if let existing = try organizer(id: id) { return existing }
        let organizer = OrganizerEntity(id: id, name: "", bio: "")
        context.insert(organizer)
        return organizer
    }

    // MARK: - Events

    func event(id: String) throws -> EventEntity? {
        let descriptor = FetchDescriptor<EventEntity>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }

    /// Find an event by id or insert a placeholder to populate.
    func findOrCreateEvent(id: String) throws -> EventEntity {
        if let existing = try event(id: id) { return existing }
        let event = EventEntity(
            id: id,
            title: "",
            eventDescription: "",
            categoryRaw: EventCategory.technology.rawValue,
            startTime: .distantPast,
            endTime: .distantPast,
            isOnline: false,
            priceTypeRaw: PriceType.free.rawValue
        )
        context.insert(event)
        return event
    }

    func allEvents() throws -> [EventEntity] {
        let descriptor = FetchDescriptor<EventEntity>(
            sortBy: [SortDescriptor(\.startTime, order: .forward)]
        )
        return try context.fetch(descriptor)
    }

    func featuredEvents() throws -> [EventEntity] {
        let descriptor = FetchDescriptor<EventEntity>(
            predicate: #Predicate { $0.isFeatured },
            sortBy: [SortDescriptor(\.startTime, order: .forward)]
        )
        return try context.fetch(descriptor)
    }

    func savedEvents() throws -> [EventEntity] {
        let descriptor = FetchDescriptor<EventEntity>(
            predicate: #Predicate { $0.isSaved },
            sortBy: [SortDescriptor(\.startTime, order: .forward)]
        )
        return try context.fetch(descriptor)
    }

    func events(inCategory category: String) throws -> [EventEntity] {
        let descriptor = FetchDescriptor<EventEntity>(
            predicate: #Predicate { $0.categoryRaw == category },
            sortBy: [SortDescriptor(\.startTime, order: .forward)]
        )
        return try context.fetch(descriptor)
    }

    func events(forOrganizer organizerId: String) throws -> [EventEntity] {
        try allEvents().filter { $0.organizer?.id == organizerId }
    }

    func count() throws -> Int {
        try context.fetchCount(FetchDescriptor<EventEntity>())
    }

    // MARK: - Persistence

    /// Phase 9A: an event the server no longer lists (404, or gone from a refresh).
    func delete(_ event: EventEntity) {
        context.delete(event)
    }

    func insert(_ event: EventEntity) {
        context.insert(event)
    }

    func save() throws {
        if context.hasChanges { try context.save() }
    }
}
