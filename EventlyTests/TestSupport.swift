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
/// Every test gets its own in-memory `ModelContainer` and its own fake API
/// (`StubServer`), so tests never share state and never touch the network.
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

    /// Fake servers stay alive as long as the test process (their
    /// `URLSession` keeps its configuration, but the server object must live).
    private static var retainedServers: [StubServer] = []

    /// A fully-wired environment on an in-memory store, logged in, talking to
    /// a FAKE Evently API (Phase 9A). By default the fake answers with JSON
    /// recorded from the real server (`RecordedEvently`); pass your own for
    /// errors or delays. Not refreshed: call a repository in the test.
    ///
    /// Phase 9B: live reconnects don't wait, and the phone's time zone is the
    /// recorded user's (Asia/Karachi), so no test depends on the Mac's zone.
    static let phoneTimeZone = "Asia/Karachi"

    static func makeEnvironment(
        server: StubServer = RecordedEvently.server(),
        phoneTimeZone: String = phoneTimeZone
    ) -> AppEnvironment {
        let container = ModelContainerFactory.makeInMemory()
        retainedContainers.append(container)
        retainedServers.append(server)
        return AppEnvironment(
            modelContainer: container,
            authSession: AuthSession(store: InMemoryTokenStore(AuthTokens(accessToken: "access-1", refreshToken: "refresh-1"))),
            urlSession: server.session,
            clock: FixedClock(now: referenceDate),
            settings: makeSettingsStore(),
            notificationScheduler: FakeNotificationScheduler(),
            backgroundCoordinator: FakeBackgroundTaskCoordinator(),
            liveRetryDelay: { _ in .zero },
            phoneTimeZone: { phoneTimeZone }
        )
    }

    /// A server that can't be reached (no connection).
    static func offlineServer() -> StubServer {
        StubServer { _, _, _ in .offline }
    }

    /// The fake scheduler injected into `makeEnvironment()`, for assertions.
    static func scheduler(of environment: AppEnvironment) -> FakeNotificationScheduler {
        environment.notificationScheduler as! FakeNotificationScheduler
    }

    /// The environment's own SwiftData stores, to put a row straight into the
    /// cache (no server round trip) or to look at what was cached.
    static func eventStore(of environment: AppEnvironment) -> EventStore {
        EventStore(context: environment.modelContainer.mainContext)
    }

    static func ticketStore(of environment: AppEnvironment) -> TicketStore {
        TicketStore(context: environment.modelContainer.mainContext)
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

/// The error `body` threw, or nil. Lets a test start several failing calls
/// with `async let` and compare their errors afterwards.
func failure(_ body: () async throws -> Void) async -> Error? {
    do {
        try await body()
        return nil
    } catch {
        return error
    }
}
