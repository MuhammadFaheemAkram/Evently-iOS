//
//  TicketsViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// A ticket paired with its event, for display. The event supplies the title,
/// date, and location; it may be nil if the event isn't cached.
struct TicketItem: Identifiable, Equatable {
    let ticket: Ticket
    let event: Event?
    var id: String { ticket.id }
}

/// Which set of tickets the Tickets screen is showing.
enum TicketTab: String, CaseIterable, Identifiable, Sendable {
    case upcoming
    case past
    var id: String { rawValue }
    var title: String { self == .upcoming ? "Upcoming" : "Past" }
}

/// Explicit UI state for Tickets.
struct TicketsState: Equatable {
    var isLoading = false
    var items: [TicketItem] = []
    var selectedTab: TicketTab = .upcoming
    var errorMessage: String?

    /// Upcoming = event in the future (or unknown date); past = event already started.
    func items(for tab: TicketTab, now: Date) -> [TicketItem] {
        items.filter { item in
            guard let start = item.event?.startTime else { return tab == .upcoming }
            return tab == .upcoming ? start >= now : start < now
        }
    }
}

/// Drives the Tickets screen: reads booked tickets from the store, pairs each
/// with its event to split upcoming/past, and cancels RSVPs.
@MainActor
@Observable
final class TicketsViewModel {
    private(set) var state = TicketsState()

    private let observeTickets: ObserveTicketsUseCase
    private let getEventDetail: GetEventDetailUseCase
    private let cancelRsvp: CancelRsvpUseCase
    private let now: () -> Date

    init(
        ticketRepository: any TicketRepository,
        eventRepository: any EventRepository,
        rsvpRepository: any RsvpRepository,
        clock: any Clock
    ) {
        self.observeTickets = ObserveTicketsUseCase(repository: ticketRepository)
        self.getEventDetail = GetEventDetailUseCase(repository: eventRepository)
        self.cancelRsvp = CancelRsvpUseCase(repository: rsvpRepository)
        self.now = { clock.now }
    }

    func onAppear() {
        reload()
    }

    func selectTab(_ tab: TicketTab) {
        state.selectedTab = tab
    }

    func cancel(_ item: TicketItem) async {
        do {
            try await cancelRsvp(eventId: item.ticket.eventId)
            reload()
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't cancel this RSVP."
        }
    }

    var visibleItems: [TicketItem] {
        state.items(for: state.selectedTab, now: now())
    }

    private func reload() {
        let tickets = (try? observeTickets()) ?? []
        state.items = tickets.map { ticket in
            TicketItem(ticket: ticket, event: try? getEventDetail(id: ticket.eventId))
        }
    }
}
