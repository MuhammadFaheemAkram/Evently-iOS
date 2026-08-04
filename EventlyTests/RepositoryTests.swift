//
//  RepositoryTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("Repositories", .serialized)
struct RepositoryTests {

    @Test("Refreshing events populates the store, offline reads reflect it")
    func eventRefreshAndRead() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()

        let upcoming = try env.eventRepository.upcomingEvents()
        let featured = try env.eventRepository.featuredEvents()

        let upcomingIds = Set(upcoming.map(\.id))
        let featuredWithinUpcoming = featured.allSatisfy { upcomingIds.contains($0.id) }
        #expect(upcoming.count == 10)
        #expect(!featured.isEmpty)
        #expect(featuredWithinUpcoming)
        // Reads are served from SwiftData without touching the service again.
        #expect(try env.eventRepository.event(id: "evt-1")?.title == "iOS Dev Summit 2026")
    }

    @Test("Category filter returns only that category")
    func categoryFilter() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()

        let design = try env.eventRepository.events(in: .design)
        let allDesign = design.allSatisfy { $0.category == .design }
        #expect(!design.isEmpty)
        #expect(allDesign)
    }

    @Test("Save then unsave updates the saved list")
    func saveUnsave() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()

        try env.savedEventRepository.setSaved(true, eventId: "evt-1")
        #expect(try env.savedEventRepository.isSaved(eventId: "evt-1"))
        #expect(try env.savedEventRepository.savedEvents().map(\.id) == ["evt-1"])

        try env.savedEventRepository.setSaved(false, eventId: "evt-1")
        #expect(try env.savedEventRepository.savedEvents().isEmpty)
    }

    @Test("RSVP creates a ticket and flags the event; cancel reverses both")
    func rsvpAndCancel() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()

        let ticket = try await env.rsvpRepository.rsvp(
            eventId: "evt-1", userName: "Alex", ticketType: .vip, note: "Front row"
        )
        #expect(ticket.eventId == "evt-1")
        #expect(try env.rsvpRepository.isRsvped(eventId: "evt-1"))
        #expect(try env.ticketRepository.tickets().count == 1)

        try await env.rsvpRepository.cancelRsvp(eventId: "evt-1")
        #expect(try env.rsvpRepository.isRsvped(eventId: "evt-1") == false)
        #expect(try env.ticketRepository.tickets().isEmpty)
    }

    @Test("Search persists results and records recent terms")
    func searchAndRecents() async throws {
        let env = TestSupport.makeEnvironment()

        let results = try await env.searchRepository.search(query: "iOS")
        #expect(results.contains { $0.id == "evt-1" })

        try env.searchRepository.addRecentSearch("iOS")
        try env.searchRepository.addRecentSearch("design")
        // The fixed clock stamps both terms identically, so assert membership
        // rather than order (ordering is covered by RecentSearchStoreTests).
        let recents = try env.searchRepository.recentSearches()
        #expect(Set(recents) == ["iOS", "design"])

        try env.searchRepository.clearRecentSearches()
        #expect(try env.searchRepository.recentSearches().isEmpty)
    }

    @Test("Schedule refresh stores sessions; bookmark persists")
    func scheduleBookmark() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.scheduleRepository.refreshSchedule(eventId: "evt-1")

        let sessions = try env.scheduleRepository.sessions(forEvent: "evt-1")
        #expect(!sessions.isEmpty)

        let first = try #require(sessions.first)
        try env.scheduleRepository.setBookmark(true, sessionId: first.id)

        let updated = try env.scheduleRepository.sessions(forEvent: "evt-1")
        #expect(updated.first { $0.id == first.id }?.isBookmarked == true)
    }

    @Test("Organizer is served from the store after an event refresh")
    func organizerOfflineFirst() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()

        let organizer = try await env.organizerRepository.organizer(id: "org-1")
        #expect(organizer.name == "TechForward")

        let hosted = try env.organizerRepository.events(forOrganizer: "org-1")
        let allOrg1 = hosted.allSatisfy { $0.organizer.id == "org-1" }
        #expect(allOrg1)
        #expect(hosted.count >= 1)
    }

    @Test("Profile is created on first access and updates persist")
    func profileUpdate() throws {
        let env = TestSupport.makeEnvironment()

        let profile = try env.profileRepository.profile()
        #expect(profile.id == "user-1")

        var edited = profile
        edited.name = "Sam Rivera"
        try env.profileRepository.updateProfile(edited)

        #expect(try env.profileRepository.profile().name == "Sam Rivera")
    }
}
