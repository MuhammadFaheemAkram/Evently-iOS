//
//  OrganizerViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Explicit UI state for the Organizer profile screen.
struct OrganizerState: Equatable {
    var isLoading = false
    var organizer: Organizer?
    var events: [Event] = []
    var errorMessage: String?
}

/// Drives the Organizer profile: the organizer (offline-first) and their events.
@MainActor
@Observable
final class OrganizerViewModel {
    let organizerId: String
    private(set) var state = OrganizerState()

    private let getOrganizer: GetOrganizerUseCase
    private let observeEvents: ObserveOrganizerEventsUseCase
    private let saveEvent: SaveEventUseCase
    private let unsaveEvent: UnsaveEventUseCase

    init(
        organizerId: String,
        organizerRepository: any OrganizerRepository,
        savedEventRepository: any SavedEventRepository
    ) {
        self.organizerId = organizerId
        self.getOrganizer = GetOrganizerUseCase(repository: organizerRepository)
        self.observeEvents = ObserveOrganizerEventsUseCase(repository: organizerRepository)
        self.saveEvent = SaveEventUseCase(repository: savedEventRepository)
        self.unsaveEvent = UnsaveEventUseCase(repository: savedEventRepository)
    }

    func onAppear() async {
        state.events = (try? observeEvents(organizerId: organizerId)) ?? []
        if state.organizer == nil && state.events.isEmpty { state.isLoading = true }
        do {
            state.organizer = try await getOrganizer(id: organizerId)
            state.events = (try? observeEvents(organizerId: organizerId)) ?? []
        } catch {
            if state.organizer == nil {
                state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't load this organizer."
            }
        }
        state.isLoading = false
    }

    func toggleSave(_ event: Event) async {
        do {
            if event.isSaved {
                try await unsaveEvent(eventId: event.id)
            } else {
                try await saveEvent(eventId: event.id)
            }
            state.events = (try? observeEvents(organizerId: organizerId)) ?? []
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't update saved events."
        }
    }
}
