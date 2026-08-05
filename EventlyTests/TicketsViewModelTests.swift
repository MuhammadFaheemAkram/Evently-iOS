//
//  TicketsViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("TicketsViewModel", .serialized)
struct TicketsViewModelTests {

    /// Seed the store with events and one RSVP for `evt-1`.
    private func seededEnvironment() async throws -> AppEnvironment {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()
        _ = try await env.rsvpRepository.rsvp(eventId: "evt-1", userName: "Alex", ticketType: .standard, note: nil)
        return env
    }

    private func makeViewModel(env: AppEnvironment, now: Date) -> TicketsViewModel {
        TicketsViewModel(
            ticketRepository: env.ticketRepository,
            eventRepository: env.eventRepository,
            rsvpRepository: env.rsvpRepository,
            clock: FixedClock(now: now)
        )
    }

    @Test("A future event's ticket appears under Upcoming")
    func upcoming() async throws {
        let env = try await seededEnvironment()
        let vm = makeViewModel(env: env, now: TestSupport.referenceDate) // Feb 2026, before the events
        vm.onAppear()

        #expect(vm.state.items.count == 1)
        #expect(vm.visibleItems.map(\.ticket.eventId) == ["evt-1"])

        vm.selectTab(.past)
        #expect(vm.visibleItems.isEmpty)
    }

    @Test("Once the event has passed, its ticket moves to Past")
    func past() async throws {
        let env = try await seededEnvironment()
        // A clock well after every seeded event.
        let future = Date(timeIntervalSince1970: 1_800_000_000) // 2027
        let vm = makeViewModel(env: env, now: future)
        vm.onAppear()

        #expect(vm.visibleItems.isEmpty) // upcoming tab
        vm.selectTab(.past)
        #expect(vm.visibleItems.map(\.ticket.eventId) == ["evt-1"])
    }

    @Test("Cancelling removes the ticket and clears the RSVP flag")
    func cancel() async throws {
        let env = try await seededEnvironment()
        let vm = makeViewModel(env: env, now: TestSupport.referenceDate)
        vm.onAppear()

        let item = try #require(vm.state.items.first)
        await vm.cancel(item)

        #expect(vm.state.items.isEmpty)
        #expect((try? env.rsvpRepository.isRsvped(eventId: "evt-1")) == false)
        #expect(try env.ticketRepository.tickets().isEmpty)
    }

    @Test("The ticket is paired with its event for display")
    func pairedWithEvent() async throws {
        let env = try await seededEnvironment()
        let vm = makeViewModel(env: env, now: TestSupport.referenceDate)
        vm.onAppear()

        let item = try #require(vm.state.items.first)
        #expect(item.event?.title == "iOS Dev Summit 2026")
    }
}
