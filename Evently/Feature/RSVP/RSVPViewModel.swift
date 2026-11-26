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
    /// Phase 9A: the chosen ticket type's SERVER id.
    var selectedOptionId: String?
    var attendeeNote = ""
    var isSubmitting = false
    var errorMessage: String?
    var bookedTicket: Ticket?
    /// Phase 9B: the seat counts update live while the form is open.
    var liveLabel: String?

    /// The event's real ticket types (Phase 9A), cheapest first.
    var options: [TicketOption] { event?.ticketOptions ?? [] }

    var selectedOption: TicketOption? {
        options.first { $0.id == selectedOptionId }
    }

    var canSubmit: Bool {
        event != nil && selectedOption.map { !$0.isSoldOut } == true && !isSubmitting
    }
}

@MainActor
@Observable
final class RSVPViewModel {
    let eventId: String
    private(set) var state = RsvpState()

    private let getEventDetail: GetEventDetailUseCase
    private let refreshEventDetail: RefreshEventDetailUseCase
    private let rsvpEvent: RsvpEventUseCase
    private let sendConfirmation: SendRsvpConfirmationUseCase
    private let scheduleReminder: ScheduleEventReminderUseCase
    private let watchLiveSeats: WatchLiveSeatsUseCase
    private let makeKey: () -> String

    /// THE IDEMPOTENCY KEY RULE (Android 8A): one key per booking ATTEMPT.
    /// - kept while the user retries the SAME choice (a timeout may hide a
    ///   booking that did happen: the same key returns that same ticket);
    /// - replaced when the choice or the note changes (a different request);
    /// - dropped after a success.
    private var idempotencyKey: String?

    init(
        eventId: String,
        eventRepository: any EventRepository,
        rsvpRepository: any RsvpRepository,
        reminderRepository: any ReminderRepository,
        liveSeatsRepository: any LiveSeatsRepository,
        makeKey: @escaping () -> String = { UUID().uuidString }
    ) {
        self.eventId = eventId
        self.watchLiveSeats = WatchLiveSeatsUseCase(repository: liveSeatsRepository)
        self.getEventDetail = GetEventDetailUseCase(repository: eventRepository)
        self.refreshEventDetail = RefreshEventDetailUseCase(repository: eventRepository)
        self.rsvpEvent = RsvpEventUseCase(repository: rsvpRepository)
        self.sendConfirmation = SendRsvpConfirmationUseCase(repository: reminderRepository)
        self.scheduleReminder = ScheduleEventReminderUseCase(repository: reminderRepository)
        self.makeKey = makeKey
    }

    /// The cached event at once, then the server's: the ticket types and the
    /// seats left must be current before anyone books.
    func onAppear() async {
        state.event = try? getEventDetail(id: eventId)
        do {
            state.event = try await refreshEventDetail(id: eventId)
        } catch {
            if state.event == nil || state.options.isEmpty {
                state.errorMessage = (error as? AppError)?.errorDescription ?? error.localizedDescription
            }
        }
        // Default: the cheapest type that still has seats.
        if state.selectedOption == nil {
            state.selectedOptionId = state.options.first { !$0.isSoldOut }?.id
        }
    }

    /// Phase 9B: while the form is visible (see `EventDetailViewModel.watchLive`).
    /// A type that sells out while the user looks turns grey and can't be
    /// booked; the server would refuse it anyway (409 SOLD_OUT).
    func watchLive() async {
        for await status in watchLiveSeats(eventId: eventId) {
            state.liveLabel = status.label
            if status == .live, let fresh = try? getEventDetail(id: eventId) {
                state.event = fresh
            }
        }
    }

    func selectOption(_ option: TicketOption) {
        guard !option.isSoldOut, option.id != state.selectedOptionId else { return }
        state.selectedOptionId = option.id
        idempotencyKey = nil // a different booking
    }

    func updateNote(_ note: String) {
        guard note != state.attendeeNote else { return }
        state.attendeeNote = note
        idempotencyKey = nil
    }

    func submit() async {
        guard let event = state.event, let option = state.selectedOption, !option.isSoldOut else {
            state.errorMessage = "Please choose a ticket type."
            return
        }
        let key = idempotencyKey ?? makeKey()
        idempotencyKey = key
        state.isSubmitting = true
        state.errorMessage = nil
        let note = state.attendeeNote.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let ticket = try await rsvpEvent(
                eventId: event.id,
                ticketOptionId: option.id,
                note: note.isEmpty ? nil : note,
                idempotencyKey: key
            )
            idempotencyKey = nil
            // Fire the confirmation and schedule a reminder (both no-op when
            // notifications are disabled).
            await sendConfirmation(event: event, ticket: ticket)
            await scheduleReminder(for: event)
            state.bookedTicket = ticket
        } catch {
            // e.g. "This event is sold out." (409 SOLD_OUT): the server's words.
            state.errorMessage = (error as? AppError)?.errorDescription
                ?? "We couldn't complete your RSVP. Please try again."
            // Seats may have changed while the form was open.
            if let fresh = try? await refreshEventDetail(id: eventId) { state.event = fresh }
        }
        state.isSubmitting = false
    }

    func acknowledgeBooking() {
        state.bookedTicket = nil
    }
}
