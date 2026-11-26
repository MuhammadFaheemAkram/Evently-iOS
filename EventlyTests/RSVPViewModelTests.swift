//
//  RSVPViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

/// Booking against the (fake) API (Phase 9A). Design Systems Summit sells
/// STANDARD at 49.00 (40 seats left) and VIP at 149.00 (4 seats left).
@MainActor
@Suite("RSVPViewModel", .serialized)
struct RSVPViewModelTests {

    /// Hands out "attempt-key-1", "attempt-key-2", … so a test can tell
    /// which booking attempt a request belonged to.
    final class KeyMaker {
        private(set) var made = 0
        func next() -> String {
            made += 1
            return "attempt-key-\(made)"
        }
    }

    /// The recorded API, where POST …/rsvp answers with a ticket for the
    /// summit (`kind`), unless `rsvp` returns something else.
    private static func server(
        kind: String = "STANDARD",
        detail: String? = nil,
        rsvp: (@Sendable () -> StubServer.Response?)? = nil
    ) -> StubServer {
        RecordedEvently.server { method, path, _ in
            if method == "POST", path.hasSuffix("/rsvp") {
                return rsvp?() ?? .json(Fixture.ticket(kind: kind), status: 201)
            }
            if method == "GET", path == "events/\(Fixture.designSummitId)", let detail {
                return .json(detail)
            }
            return nil
        }
    }

    private func makeViewModel(
        server: StubServer? = nil,
        keys: KeyMaker = KeyMaker()
    ) -> (RSVPViewModel, AppEnvironment) {
        let environment = TestSupport.makeEnvironment(server: server ?? Self.server())
        let vm = RSVPViewModel(
            eventId: Fixture.designSummitId,
            eventRepository: environment.eventRepository,
            rsvpRepository: environment.rsvpRepository,
            reminderRepository: environment.reminderRepository,
            liveSeatsRepository: environment.liveSeatsRepository,
            makeKey: keys.next
        )
        return (vm, environment)
    }

    // The form offers the event's REAL ticket types, cheapest preselected.
    @Test("onAppear loads the event and defaults to the cheapest option with seats")
    func onAppearDefaults() async {
        let (vm, _) = makeViewModel()
        await vm.onAppear()

        #expect(vm.state.event?.title == "Design Systems Summit")
        #expect(vm.state.options.map(\.type) == [.standard, .vip])
        #expect(vm.state.selectedOptionId == Fixture.standardOptionId)
        #expect(vm.state.canSubmit)

        // A free event: its one FREE type is preselected and labelled "Free".
        let freeDetail = Fixture.eventDetail(ticketTypes: { types in
            types = [["id": "free-option", "kind": "FREE", "price": "0.00", "currency": "USD", "capacity": 100, "seatsLeft": 100]]
        })
        let (freeVM, _) = makeViewModel(server: Self.server(detail: freeDetail))
        await freeVM.onAppear()
        #expect(freeVM.state.selectedOption?.type == .free)
        #expect(freeVM.state.selectedOption?.priceLabel == "Free")
    }

    // A sold-out type is shown but can't be picked; the default skips it.
    @Test("A sold-out option is skipped by default and can't be selected")
    func soldOut() async throws {
        let detail = Fixture.eventDetail(ticketTypes: { types in
            types[0]["seatsLeft"] = 0 // STANDARD sold out
        })
        let (vm, _) = makeViewModel(server: Self.server(detail: detail))
        await vm.onAppear()

        let standard = try #require(vm.state.options.first { $0.id == Fixture.standardOptionId })
        #expect(standard.isSoldOut)
        #expect(vm.state.selectedOptionId == Fixture.vipOptionId)

        vm.selectOption(standard)
        #expect(vm.state.selectedOptionId == Fixture.vipOptionId) // unchanged
    }

    // The whole booking: request, cache, notifications.
    @Test("Submitting creates a ticket, flags the event, and fires the effect")
    func submitBooks() async throws {
        let server = Self.server(kind: "VIP")
        let (vm, env) = makeViewModel(server: server)
        await vm.onAppear()
        let vip = try #require(vm.state.options.first { $0.type == .vip })
        vm.selectOption(vip)
        vm.updateNote("Front row please")
        await vm.submit()

        let ticket = try #require(vm.state.bookedTicket)
        #expect(ticket.eventId == Fixture.designSummitId)
        #expect(ticket.ticketType == .vip)
        #expect(!vm.state.isSubmitting)

        // The request: the chosen type's SERVER id, the note, and a key.
        let request = try #require(server.requests("POST", "events/\(Fixture.designSummitId)/rsvp").first)
        #expect(request.bodyJSON["ticketTypeId"] as? String == Fixture.vipOptionId)
        #expect(request.bodyJSON["attendeeNote"] as? String == "Front row please")
        #expect(request.header("Idempotency-Key") == "attempt-key-1")

        // Persisted in the store.
        #expect((try? env.rsvpRepository.isRsvped(eventId: Fixture.designSummitId)) == true)
        #expect(try env.ticketRepository.tickets().count == 1)

        // Notifications: a confirmation was sent and a reminder scheduled.
        let scheduler = TestSupport.scheduler(of: env)
        #expect(scheduler.sentConfirmations.contains { $0.eventId == Fixture.designSummitId })
        #expect(scheduler.scheduledReminders.contains { $0.eventId == Fixture.designSummitId })
    }

    // Nothing to book before the event (and its ticket types) loaded.
    @Test("canSubmit gates on an event and a selected type")
    func validation() async {
        let (vm, _) = makeViewModel()
        // Before onAppear there's no event.
        #expect(!vm.state.canSubmit)
        await vm.submit()
        #expect(vm.state.errorMessage != nil)
        #expect(vm.state.bookedTicket == nil)
    }

    // The "You're going!" sheet shows once.
    @Test("acknowledgeBooking clears the one-shot effect")
    func acknowledge() async {
        let (vm, _) = makeViewModel()
        await vm.onAppear()
        await vm.submit()
        #expect(vm.state.bookedTicket != nil)

        vm.acknowledgeBooking()
        #expect(vm.state.bookedTicket == nil)
    }

    // THE IDEMPOTENCY RULE. A timeout may hide a booking that DID happen: the
    // retry must send the SAME key so the server returns that ticket instead
    // of booking (and charging) a second seat.
    @Test("Retrying the same choice after a failure reuses the Idempotency-Key; a success drops it")
    func retryReusesKey() async throws {
        let attempts = Counter()
        let server = Self.server(rsvp: {
            attempts.next() == 1 ? .offline : nil // first attempt: the connection drops
        })
        let (vm, _) = makeViewModel(server: server)
        await vm.onAppear()

        await vm.submit()
        #expect(vm.state.errorMessage == AppError.network.errorDescription)
        #expect(vm.state.bookedTicket == nil)

        await vm.submit() // the user taps "Retry"
        #expect(vm.state.bookedTicket != nil)

        await vm.submit() // a NEW booking after the success
        let keys = server.requests("POST", "events/\(Fixture.designSummitId)/rsvp").map { $0.header("Idempotency-Key") }
        #expect(keys == ["attempt-key-1", "attempt-key-1", "attempt-key-2"])
    }

    // A different ticket type or note is a different request: reusing the
    // old key would make the server return the OLD answer.
    @Test("Changing the option or the note makes a new Idempotency-Key")
    func changeMakesNewKey() async throws {
        let server = Self.server(rsvp: {
            .json(#"{"detail":"This ticket type is sold out.","code":"SOLD_OUT"}"#, status: 409)
        })
        let (vm, _) = makeViewModel(server: server)
        await vm.onAppear()

        await vm.submit()                                   // key 1
        #expect(vm.state.errorMessage == "This ticket type is sold out.") // the server's words
        await vm.submit()                                   // same choice: key 1 again
        let vip = try #require(vm.state.options.first { $0.id == Fixture.vipOptionId })
        vm.selectOption(vip)
        await vm.submit()                                   // other type: key 2
        vm.updateNote("Vegetarian lunch")
        await vm.submit()                                   // other note: key 3
        vm.updateNote("Vegetarian lunch")                   // not a change
        await vm.submit()                                   // still key 3

        let requests = server.requests("POST", "events/\(Fixture.designSummitId)/rsvp")
        #expect(requests.map { $0.header("Idempotency-Key") } == [
            "attempt-key-1", "attempt-key-1", "attempt-key-2", "attempt-key-3", "attempt-key-3",
        ])
        #expect(requests.map { $0.bodyJSON["ticketTypeId"] as? String } == [
            Fixture.standardOptionId, Fixture.standardOptionId, Fixture.vipOptionId, Fixture.vipOptionId, Fixture.vipOptionId,
        ])
    }
}
