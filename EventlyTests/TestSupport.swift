//
//  TestSupport.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData
@testable import Evently

/// Shared helpers for building isolated, in-memory test fixtures.
///
/// Every test gets its own in-memory `ModelContainer`, so suites never share
/// state, and the fake services run with zero artificial delay for speed.
@MainActor
enum TestSupport {
    /// A fixed reference date used by tests that depend on "now".
    static let referenceDate = Date(timeIntervalSince1970: 1_770_000_000) // 2026-02-01

    /// Keeps every test container alive for the process lifetime. A `ModelContext`
    /// does not strongly retain its `ModelContainer`, so without this the
    /// container would deallocate and using the context would trap inside
    /// SwiftData. Leaking a few in-memory containers in a test process is fine.
    private static var retainedContainers: [ModelContainer] = []

    /// Fresh in-memory context, isolated per call.
    static func makeContext() -> ModelContext {
        let container = ModelContainerFactory.makeInMemory()
        retainedContainers.append(container)
        return container.mainContext
    }

    /// An isolated, ephemeral settings store so tests never touch standard
    /// `UserDefaults`.
    static func makeSettingsStore() -> SettingsStore {
        let suite = "evently.tests.\(UUID().uuidString)"
        return SettingsStore(defaults: UserDefaults(suiteName: suite) ?? .standard)
    }

    /// A fully-wired environment on an in-memory store with instant fakes.
    /// Not seeded — refresh a repository explicitly in the test.
    ///
    /// The container is retained here so callers that keep only the view model
    /// (not the environment) don't have it deallocate out from under them.
    static func makeEnvironment() -> AppEnvironment {
        let container = ModelContainerFactory.makeInMemory()
        retainedContainers.append(container)
        return AppEnvironment(
            modelContainer: container,
            clock: FixedClock(now: referenceDate),
            settings: makeSettingsStore(),
            notificationScheduler: FakeNotificationScheduler(),
            backgroundCoordinator: FakeBackgroundTaskCoordinator(),
            eventService: FakeEventService(artificialDelay: .zero),
            organizerService: FakeOrganizerService(artificialDelay: .zero),
            scheduleService: FakeScheduleService(artificialDelay: .zero)
        )
    }

    /// Environment with a custom event service (e.g. a failing one), container
    /// retained for the process lifetime.
    static func makeEnvironment(eventService: any EventService) -> AppEnvironment {
        let container = ModelContainerFactory.makeInMemory()
        retainedContainers.append(container)
        return AppEnvironment(
            modelContainer: container,
            clock: FixedClock(now: referenceDate),
            settings: makeSettingsStore(),
            notificationScheduler: FakeNotificationScheduler(),
            backgroundCoordinator: FakeBackgroundTaskCoordinator(),
            eventService: eventService,
            organizerService: FakeOrganizerService(artificialDelay: .zero),
            scheduleService: FakeScheduleService(artificialDelay: .zero)
        )
    }

    /// The fake scheduler injected into `makeEnvironment()`, for assertions.
    static func scheduler(of environment: AppEnvironment) -> FakeNotificationScheduler {
        environment.notificationScheduler as! FakeNotificationScheduler
    }

    /// Build a sample event entity for store-level tests.
    static func makeEvent(
        id: String,
        title: String = "Sample Event",
        category: EventCategory = .technology,
        isFeatured: Bool = false,
        isSaved: Bool = false,
        isRsvped: Bool = false,
        start: Date = referenceDate
    ) -> EventEntity {
        EventEntity(
            id: id,
            title: title,
            eventDescription: "A sample event for testing.",
            categoryRaw: category.rawValue,
            startTime: start,
            endTime: start.addingTimeInterval(3600),
            isOnline: true,
            attendeeCount: 100,
            priceTypeRaw: PriceType.free.rawValue,
            isFeatured: isFeatured,
            isSaved: isSaved,
            isRsvped: isRsvped
        )
    }
}
