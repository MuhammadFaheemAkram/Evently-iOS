//
//  TicketsViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

/// The Tickets tab against the recorded API (Phase 9A): one REGISTERED ticket
/// for "Android Builders Connect" (25 Nov 2026), an event that is NOT in the
/// recorded events list: the ticket carries its own copy of the event.
@MainActor
@Suite("TicketsViewModel", .serialized)
struct TicketsViewModelTests {

    private func makeViewModel(env: AppEnvironment, now: Date) -> TicketsViewModel {
        TicketsViewModel(
            ticketRepository: env.ticketRepository,
            eventRepository: env.eventRepository,
            rsvpRepository: env.rsvpRepository,
            clock: FixedClock(now: now)
        )
    }

    // The clock says Feb 2026: the Nov 2026 event is still ahead.
    @Test("A future event's ticket appears under Upcoming")
    func upcoming() async throws {
        let env = TestSupport.makeEnvironment()
        let vm = makeViewModel(env: env, now: TestSupport.referenceDate)
        await vm.onAppear()

        #expect(vm.state.items.count == 1)
        #expect(vm.visibleItems.map(\.ticket.eventId) == [Fixture.androidBuildersId])
        #expect(vm.state.errorMessage == nil)

        vm.selectTab(.past)
        #expect(vm.visibleItems.isEmpty)
    }

    @Test("Once the event has passed, its ticket moves to Past")
    func past() async throws {
        let env = TestSupport.makeEnvironment()
        // A clock well after the event.
        let future = Date(timeIntervalSince1970: 1_800_000_000) // 2027
        let vm = makeViewModel(env: env, now: future)
        await vm.onAppear()

        #expect(vm.visibleItems.isEmpty) // upcoming tab
        vm.selectTab(.past)
        #expect(vm.visibleItems.map(\.ticket.eventId) == [Fixture.androidBuildersId])
    }

    // Phase 9A: cancel is by TICKET id, and the ticket stays, marked cancelled.
    @Test("Cancelling marks the ticket cancelled and clears the RSVP flag")
    func cancel() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)
        // The ticket's event, cached and flagged as booked.
        let store = TestSupport.eventStore(of: env)
        store.insert(TestSupport.makeEvent(id: Fixture.androidBuildersId, title: "Android Builders Connect", isRsvped: true))
        try store.save()
        let vm = makeViewModel(env: env, now: TestSupport.referenceDate)
        await vm.onAppear()

        let item = try #require(vm.state.items.first)
        await vm.cancel(item)

        #expect(server.requests("POST", "me/tickets/\(Fixture.ticketId)/cancel").count == 1)
        let cancelled = try #require(vm.state.items.first)
        #expect(cancelled.ticket.status == .cancelled)
        #expect(cancelled.ticket.isActive == false)
        #expect((try? env.rsvpRepository.isRsvped(eventId: Fixture.androidBuildersId)) == false)
        #expect(vm.state.errorMessage == nil)
    }

    // Before 9A a ticket lost its title when its event left the cache; now
    // the ticket carries the event, and a cached event only adds extras.
    @Test("The ticket shows its event even when the event isn't cached")
    func pairedWithEvent() async throws {
        let env = TestSupport.makeEnvironment()
        let vm = makeViewModel(env: env, now: TestSupport.referenceDate)
        await vm.onAppear()

        let item = try #require(vm.state.items.first)
        #expect(item.event == nil)
        #expect(item.ticket.eventTitle == "Android Builders Connect")
        #expect(item.ticket.eventLocation.displayLabel == "Innovation Hub · San Francisco")

        // Once the event is cached, the item is paired with it.
        let store = TestSupport.eventStore(of: env)
        store.insert(TestSupport.makeEvent(id: Fixture.androidBuildersId, title: "Android Builders Connect"))
        try store.save()
        await vm.onAppear()
        #expect(vm.state.items.first?.event?.title == "Android Builders Connect")
    }

    // Offline, the cached tickets stay on screen (no error over them).
    @Test("Offline, cached tickets stay and no error covers them")
    func offlineKeepsCache() async throws {
        let isOnline = Flag(true)
        let env = TestSupport.makeEnvironment(server: RecordedEvently.server(isOnline: isOnline))
        let vm = makeViewModel(env: env, now: TestSupport.referenceDate)
        await vm.onAppear()

        isOnline.value = false
        await vm.onAppear()

        #expect(vm.state.items.count == 1)
        #expect(vm.state.errorMessage == nil)
    }
}
