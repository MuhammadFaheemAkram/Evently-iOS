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

    /// A fully-wired environment on an in-memory store with instant fakes.
    /// Not seeded — call `bootstrapSeed(_:)` or a repository refresh explicitly.
    static func makeEnvironment() -> AppEnvironment {
        AppEnvironment(
            modelContainer: ModelContainerFactory.makeInMemory(),
            clock: FixedClock(now: referenceDate),
            eventService: FakeEventService(artificialDelay: .zero),
            organizerService: FakeOrganizerService(artificialDelay: .zero),
            scheduleService: FakeScheduleService(artificialDelay: .zero)
        )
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
