//
//  RepositoryTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

/// The live repositories against the recorded API (Phase 9A): server first,
/// SwiftData as the cache the screens read.
@MainActor
@Suite("Repositories", .serialized)
struct RepositoryTests {

    // After one refresh, every list screen can read from the cache offline.
    @Test("Refreshing events populates the store, offline reads reflect it")
    func eventRefreshAndRead() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()
        let requestsAfterRefresh = server.requests.count

        let upcoming = try env.eventRepository.upcomingEvents()
        let featured = try env.eventRepository.featuredEvents()

        let upcomingIds = Set(upcoming.map(\.id))
        let featuredWithinUpcoming = featured.allSatisfy { upcomingIds.contains($0.id) }
        #expect(upcoming.count == 7)
        #expect(featured.count == 2)
        #expect(featuredWithinUpcoming)
        // Soonest first.
        #expect(upcoming.map(\.startTime) == upcoming.map(\.startTime).sorted())
        // Reads are served from SwiftData without asking the server again.
        #expect(try env.eventRepository.event(id: Fixture.designSummitId)?.title == "Design Systems Summit")
        #expect(server.requests.count == requestsAfterRefresh)
    }

    // Category chips read the cache.
    @Test("Category filter returns only that category")
    func categoryFilter() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()

        let design = try env.eventRepository.events(in: .design)
        #expect(design.map(\.id) == [Fixture.designSummitId])
        #expect(try env.eventRepository.events(in: .community).isEmpty)
    }

    // Saved is the user's on the server: PUT to save, DELETE to unsave.
    @Test("Save then unsave updates the saved list")
    func saveUnsave() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()

        try await env.savedEventRepository.setSaved(true, eventId: Fixture.designSummitId)
        #expect(try env.savedEventRepository.isSaved(eventId: Fixture.designSummitId))
        #expect(try env.savedEventRepository.savedEvents().map(\.id) == [Fixture.designSummitId])
        #expect(server.requests("PUT", "me/saved-events/\(Fixture.designSummitId)").count == 1)

        try await env.savedEventRepository.setSaved(false, eventId: Fixture.designSummitId)
        #expect(try env.savedEventRepository.savedEvents().isEmpty)
        #expect(server.requests("DELETE", "me/saved-events/\(Fixture.designSummitId)").count == 1)
    }

    // Booking creates a ticket; cancelling keeps it, marked cancelled (the
    // server keeps cancelled tickets too), and clears the RSVP flag.
    @Test("RSVP creates a ticket and flags the event; cancel marks the ticket cancelled")
    func rsvpAndCancel() async throws {
        let server = RecordedEvently.server { method, path, _ in
            if method == "POST", path.hasSuffix("/rsvp") { return .json(Fixture.ticket(kind: "VIP"), status: 201) }
            if method == "POST", path.hasSuffix("/cancel") { return .json(Fixture.ticket(kind: "VIP", status: "CANCELLED")) }
            return nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()

        let ticket = try await env.rsvpRepository.rsvp(
            eventId: Fixture.designSummitId, ticketOptionId: Fixture.vipOptionId, note: "Front row", idempotencyKey: "key-repository-1"
        )
        #expect(ticket.eventId == Fixture.designSummitId)
        #expect(ticket.ticketType == .vip)
        #expect(try env.rsvpRepository.isRsvped(eventId: Fixture.designSummitId))
        #expect(try env.ticketRepository.tickets().count == 1)

        try await env.rsvpRepository.cancelTicket(id: ticket.id)
        #expect(try env.rsvpRepository.isRsvped(eventId: Fixture.designSummitId) == false)
        let cancelled = try #require(try env.ticketRepository.ticket(id: ticket.id))
        #expect(cancelled.status == .cancelled)
        #expect(cancelled.isActive == false)
        #expect(try env.ticketRepository.tickets().count == 1) // kept, marked
    }

    // Server search (full text) caches its results; recent terms stay local.
    @Test("Search persists results and records recent terms")
    func searchAndRecents() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)

        let results = try await env.searchRepository.search(query: " workshop ")
        // The server matched the summit by its DESCRIPTION ("A focused workshop…").
        #expect(results.map(\.id) == [Fixture.designSummitId, Fixture.learningHabitsId])
        #expect(server.requests("GET", "events").first?.query?.contains("q=workshop") == true)
        #expect(try env.eventRepository.event(id: Fixture.learningHabitsId) != nil) // cached

        try env.searchRepository.addRecentSearch("workshop")
        try env.searchRepository.addRecentSearch("design")
        // The fixed clock stamps both terms identically, so assert membership
        // rather than order (ordering is covered by RecentSearchStoreTests).
        let recents = try env.searchRepository.recentSearches()
        #expect(Set(recents) == ["workshop", "design"])

        try env.searchRepository.clearRecentSearches()
        #expect(try env.searchRepository.recentSearches().isEmpty)
    }

    // Bookmarks are the user's on the server, like saved events.
    @Test("Schedule refresh stores sessions; bookmark persists")
    func scheduleBookmark() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)
        try await env.scheduleRepository.refreshSchedule(eventId: Fixture.designSummitId)

        let sessions = try env.scheduleRepository.sessions(forEvent: Fixture.designSummitId)
        #expect(sessions.map(\.title) == ["Welcome and check-in", "Design trends in practice", "Community Q&A and next steps"])

        let first = try #require(sessions.first)
        try await env.scheduleRepository.setBookmark(true, sessionId: first.id)

        let updated = try env.scheduleRepository.sessions(forEvent: Fixture.designSummitId)
        #expect(updated.first { $0.id == first.id }?.isBookmarked == true)
        #expect(server.requests("PUT", "me/bookmarks/\(first.id)").count == 1)
    }

    // The organizer screen asks the server, and falls back to the cache offline.
    @Test("Organizer comes from the server, and from the cache when offline")
    func organizerOfflineFallback() async throws {
        let isOnline = Flag(true)
        let env = TestSupport.makeEnvironment(server: RecordedEvently.server(isOnline: isOnline))

        let organizer = try await env.organizerRepository.organizer(id: Fixture.designLoopId)
        #expect(organizer.name == "Design Loop")
        #expect(organizer.totalEvents == 1)

        let hosted = try env.organizerRepository.events(forOrganizer: Fixture.designLoopId)
        #expect(hosted.map(\.id) == [Fixture.designSummitId])

        isOnline.value = false
        let cached = try await env.organizerRepository.organizer(id: Fixture.designLoopId)
        #expect(cached.name == "Design Loop")
        // Never seen and offline: nothing to fall back to.
        await #expect(throws: AppError.network) {
            _ = try await env.organizerRepository.organizer(id: "00000000-0000-0000-0000-000000000000")
        }
    }

    // Phase 9A: no built-in demo profile any more; it's GET /auth/me.
    @Test("Profile is nil until downloaded, and updates go through the server")
    func profileUpdate() async throws {
        let server = RecordedEvently.server { method, path, _ in
            method == "PATCH" && path == "auth/me" ? .json(Fixture.me(fullName: "Sam Rivera")) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        #expect(try env.profileRepository.profile() == nil)

        let profile = try await env.profileRepository.refreshProfile()
        #expect(profile.id == "a92a8118-3822-46fa-9ece-a35803ad8272")
        #expect(try env.profileRepository.profile()?.name == "Alex Morgan")

        var edited = profile
        edited.name = "Sam Rivera"
        try await env.profileRepository.updateProfile(edited)

        #expect(server.requests("PATCH", "auth/me").first?.bodyJSON["fullName"] as? String == "Sam Rivera")
        #expect(try env.profileRepository.profile()?.name == "Sam Rivera")
    }
}
