//
//  DemoDataSeeder.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Seeds the SwiftData store from bundled JSON on first launch.
///
/// This is what makes the app offline-first from the very first run: rather than
/// waiting on the (fake) network, the store is populated directly from the same
/// seed resources the services use. It is idempotent — it only seeds when the
/// store is empty.
@MainActor
final class DemoDataSeeder {
    private let loader: BundledJSONLoader
    private let eventStore: EventStore
    private let scheduleStore: ScheduleStore
    private let profileStore: ProfileStore

    init(
        loader: BundledJSONLoader = BundledJSONLoader(),
        eventStore: EventStore,
        scheduleStore: ScheduleStore,
        profileStore: ProfileStore
    ) {
        self.loader = loader
        self.eventStore = eventStore
        self.scheduleStore = scheduleStore
        self.profileStore = profileStore
    }

    /// Populate the store if it has no events yet.
    func seedIfNeeded() throws {
        guard try eventStore.count() == 0 else { return }
        try seedEventsAndOrganizers()
        try seedSchedule()
        try seedProfile()
    }

    private func seedEventsAndOrganizers() throws {
        let events = try loader.loadArray("events", as: EventDTO.self)
        try EventUpsert.upsert(events, into: eventStore)
    }

    private func seedSchedule() throws {
        let sessions = try loader.loadArray("schedule", as: ScheduleSessionDTO.self)
        for dto in sessions {
            let session = try scheduleStore.findOrCreateSession(id: dto.id)
            ScheduleSessionMapper.apply(dto, to: session)
        }
        try scheduleStore.save()
    }

    private func seedProfile() throws {
        let defaults = ProfileRepositoryLive.defaultProfile
        _ = try profileStore.findOrCreateProfile(
            default: UserProfileEntity(
                id: defaults.id,
                name: defaults.name,
                email: defaults.email,
                avatarURL: defaults.avatarURL
            )
        )
        try profileStore.save()
    }
}
