//
//  RSVPViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("RSVPViewModel", .serialized)
struct RSVPViewModelTests {

    private func makeViewModel(eventId: String, env: AppEnvironment? = nil) -> (RSVPViewModel, AppEnvironment) {
        let environment = env ?? TestSupport.makeEnvironment()
        let vm = RSVPViewModel(
            eventId: eventId,
            eventRepository: environment.eventRepository,
            rsvpRepository: environment.rsvpRepository,
            profileRepository: environment.profileRepository,
            reminderRepository: environment.reminderRepository
        )
        return (vm, environment)
    }

    @Test("onAppear loads the event and defaults the ticket type by price")
    func onAppearDefaults() async {
        let (paidVM, _) = makeViewModel(eventId: "evt-1")   // paid
        await paidVM.onAppear()
        #expect(paidVM.state.event?.title == "iOS Dev Summit 2026")
        #expect(paidVM.state.selectedTicketType == .standard)

        let (freeVM, _) = makeViewModel(eventId: "evt-5")   // free
        await freeVM.onAppear()
        #expect(freeVM.state.selectedTicketType == .free)
    }

    @Test("Submitting creates a ticket, flags the event, and fires the effect")
    func submitBooks() async throws {
        let (vm, env) = makeViewModel(eventId: "evt-1")
        await vm.onAppear()
        vm.selectTicketType(.vip)
        vm.updateNote("Front row please")
        await vm.submit()

        let ticket = try #require(vm.state.bookedTicket)
        #expect(ticket.eventId == "evt-1")
        #expect(ticket.ticketType == .vip)
        #expect(!vm.state.isSubmitting)

        // Persisted in the store.
        #expect((try? env.rsvpRepository.isRsvped(eventId: "evt-1")) == true)
        #expect(try env.ticketRepository.tickets().count == 1)

        // Notifications: a confirmation was sent and a reminder scheduled.
        let scheduler = TestSupport.scheduler(of: env)
        #expect(scheduler.sentConfirmations.contains { $0.eventId == "evt-1" })
        #expect(scheduler.scheduledReminders.contains { $0.eventId == "evt-1" })
    }

    @Test("canSubmit gates on an event and a selected type")
    func validation() async {
        let (vm, _) = makeViewModel(eventId: "evt-1")
        // Before onAppear there's no event.
        #expect(!vm.state.canSubmit)
        await vm.submit()
        #expect(vm.state.errorMessage != nil)
        #expect(vm.state.bookedTicket == nil)
    }

    @Test("acknowledgeBooking clears the one-shot effect")
    func acknowledge() async {
        let (vm, _) = makeViewModel(eventId: "evt-1")
        await vm.onAppear()
        await vm.submit()
        #expect(vm.state.bookedTicket != nil)

        vm.acknowledgeBooking()
        #expect(vm.state.bookedTicket == nil)
    }
}
