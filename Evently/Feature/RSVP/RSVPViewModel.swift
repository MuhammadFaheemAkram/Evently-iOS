//
//  RSVPViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Explicit UI state for the RSVP flow.
struct RsvpState: Equatable {
    var event: Event?
    var selectedTicketType: TicketType?
    var attendeeNote = ""
    var isSubmitting = false
    var errorMessage: String?

    /// Set on a successful booking — the view consumes this once to navigate to
    /// the new ticket, then acknowledges it.
    var bookedTicket: Ticket?

    var canSubmit: Bool {
        event != nil && selectedTicketType != nil && !isSubmitting
    }
}

/// Drives the RSVP flow: pick a ticket type, add a note, confirm, and hand off
/// to Tickets. Validation gates submission; a one-shot `bookedTicket` effect
/// drives the navigate-to-ticket transition.
@MainActor
@Observable
final class RSVPViewModel {
    let eventId: String
    private(set) var state = RsvpState()

    private let getEventDetail: GetEventDetailUseCase
    private let refreshEventDetail: RefreshEventDetailUseCase
    private let rsvpEvent: RsvpEventUseCase
    private let profileRepository: any ProfileRepository
    private let sendConfirmation: SendRsvpConfirmationUseCase
    private let scheduleReminder: ScheduleEventReminderUseCase

    init(
        eventId: String,
        eventRepository: any EventRepository,
        rsvpRepository: any RsvpRepository,
        profileRepository: any ProfileRepository,
        reminderRepository: any ReminderRepository
    ) {
        self.eventId = eventId
        self.getEventDetail = GetEventDetailUseCase(repository: eventRepository)
        self.refreshEventDetail = RefreshEventDetailUseCase(repository: eventRepository)
        self.rsvpEvent = RsvpEventUseCase(repository: rsvpRepository)
        self.profileRepository = profileRepository
        self.sendConfirmation = SendRsvpConfirmationUseCase(repository: reminderRepository)
        self.scheduleReminder = ScheduleEventReminderUseCase(repository: reminderRepository)
    }

    func onAppear() async {
        state.event = try? getEventDetail(id: eventId)
        // If reached without a cached event (e.g. a deep link), fetch it.
        if state.event == nil {
            try? await refreshEventDetail(id: eventId)
            state.event = try? getEventDetail(id: eventId)
        }
        // Default the selection to a sensible tier for the event's price.
        if state.selectedTicketType == nil {
            state.selectedTicketType = state.event?.priceType == .free ? .free : .standard
        }
    }

    func selectTicketType(_ type: TicketType) {
        state.selectedTicketType = type
    }

    func updateNote(_ note: String) {
        state.attendeeNote = note
    }

    func submit() async {
        guard let event = state.event, let ticketType = state.selectedTicketType else {
            state.errorMessage = "Please choose a ticket type."
            return
        }
        state.isSubmitting = true
        state.errorMessage = nil

        let userName = (try? profileRepository.profile().name) ?? "Guest"
        let note = state.attendeeNote.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            let ticket = try await rsvpEvent(
                eventId: event.id,
                userName: userName,
                ticketType: ticketType,
                note: note.isEmpty ? nil : note
            )
            // Fire the confirmation and schedule a reminder (both no-op when
            // notifications are disabled).
            await sendConfirmation(event: event, ticket: ticket)
            await scheduleReminder(for: event)
            state.bookedTicket = ticket
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription
                ?? "We couldn't complete your RSVP. Please try again."
        }
        state.isSubmitting = false
    }

    /// Called by the view after it has handled the navigate-to-ticket effect.
    func acknowledgeBooking() {
        state.bookedTicket = nil
    }
}
