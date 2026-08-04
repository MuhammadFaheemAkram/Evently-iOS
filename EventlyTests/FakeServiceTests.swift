//
//  FakeServiceTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("Fake services", .serialized)
struct FakeServiceTests {

    private let events = FakeEventService(artificialDelay: .zero)
    private let organizers = FakeOrganizerService(artificialDelay: .zero)
    private let schedule = FakeScheduleService(artificialDelay: .zero)

    @Test("Featured events are all flagged featured")
    func featured() async throws {
        let featured = try await events.featuredEvents()
        let allFeatured = featured.allSatisfy(\.isFeatured)
        #expect(!featured.isEmpty)
        #expect(allFeatured)
    }

    @Test("Upcoming events are sorted by start time")
    func upcomingSorted() async throws {
        let upcoming = try await events.upcomingEvents()
        let isSorted = upcoming == upcoming.sorted { $0.startTime < $1.startTime }
        #expect(upcoming.count >= 2)
        #expect(isSorted)
    }

    @Test("Search matches title, organizer, or city")
    func search() async throws {
        let byTitle = try await events.searchEvents(query: "iOS")
        #expect(byTitle.contains { $0.id == "evt-1" })

        let empty = try await events.searchEvents(query: "   ")
        #expect(empty.isEmpty)
    }

    @Test("Event detail throws notFound for unknown id")
    func detailNotFound() async {
        do {
            _ = try await events.eventDetail(id: "does-not-exist")
            Issue.record("Expected eventDetail to throw for an unknown id")
        } catch {
            #expect(error as? AppError == .notFound)
        }
    }

    @Test("RSVP returns a ticket for the requested event")
    func rsvp() async throws {
        let request = RsvpRequestDTO(eventId: "evt-1", userName: "Alex", ticketType: "standard", attendeeNote: nil)
        let ticket = try await events.rsvp(request)
        #expect(ticket.eventId == "evt-1")
        #expect(!ticket.qrCodeText.isEmpty)
    }

    @Test("Error toggle surfaces a network error")
    func errorToggle() async {
        let failing = FakeEventService(artificialDelay: .zero, shouldThrowError: true)
        do {
            _ = try await failing.featuredEvents()
            Issue.record("Expected featuredEvents to throw when error toggle is on")
        } catch {
            #expect(error as? AppError == .network)
        }
    }

    @Test("Organizer service returns a known organizer")
    func organizer() async throws {
        let org = try await organizers.organizer(id: "org-1")
        #expect(org.name == "TechForward")
    }

    @Test("Schedule service filters sessions by event")
    func scheduleFilter() async throws {
        let sessions = try await schedule.schedule(eventId: "evt-1")
        let allMatch = sessions.allSatisfy { $0.eventId == "evt-1" }
        #expect(!sessions.isEmpty)
        #expect(allMatch)
    }
}
