//
//  DiscoverViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Explicit UI state for Discover — every async surface models loading /
/// success / empty / error (see `00-CONVENTIONS.md` §3.7).
struct DiscoverState: Equatable {
    var isLoading = false
    var isRefreshing = false
    var featured: [Event] = []
    var upcoming: [Event] = []
    var selectedCategory: EventCategory?
    var errorMessage: String?
    var hasLoaded = false

    var isEmpty: Bool { featured.isEmpty && upcoming.isEmpty }
}

/// Drives the Discover screen.
///
/// Offline-first: it reads cached events from the store immediately, then
/// refreshes from the (fake) API and re-reads. Save/unsave and category changes
/// re-read from the store so the UI always reflects the single source of truth.
@MainActor
@Observable
final class DiscoverViewModel {
    private(set) var state = DiscoverState()

    private let refreshEvents: RefreshEventsUseCase
    private let observeFeatured: ObserveFeaturedEventsUseCase
    private let observeUpcoming: ObserveUpcomingEventsUseCase
    private let saveEvent: SaveEventUseCase
    private let unsaveEvent: UnsaveEventUseCase

    init(eventRepository: any EventRepository, savedEventRepository: any SavedEventRepository) {
        self.refreshEvents = RefreshEventsUseCase(repository: eventRepository)
        self.observeFeatured = ObserveFeaturedEventsUseCase(repository: eventRepository)
        self.observeUpcoming = ObserveUpcomingEventsUseCase(repository: eventRepository)
        self.saveEvent = SaveEventUseCase(repository: savedEventRepository)
        self.unsaveEvent = UnsaveEventUseCase(repository: savedEventRepository)
    }

    /// First appearance: show cached data, then refresh from the network.
    func onAppear() async {
        guard !state.hasLoaded else { return }
        readFromStore()
        if state.isEmpty { state.isLoading = true }
        await refresh()
        state.isLoading = false
        state.hasLoaded = true
    }

    /// Pull-to-refresh and retry entry point.
    func refresh() async {
        state.isRefreshing = true
        state.errorMessage = nil
        do {
            try await refreshEvents()
            readFromStore()
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription
                ?? "We couldn't refresh events. Pull to try again."
        }
        state.isRefreshing = false
    }

    func selectCategory(_ category: EventCategory?) {
        state.selectedCategory = category
        readFromStore()
    }

    func toggleSave(_ event: Event) {
        do {
            if event.isSaved {
                try unsaveEvent(eventId: event.id)
            } else {
                try saveEvent(eventId: event.id)
            }
            readFromStore()
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't update saved events."
        }
    }

    // MARK: - Private

    private func readFromStore() {
        state.featured = (try? observeFeatured()) ?? []
        state.upcoming = (try? observeUpcoming(category: state.selectedCategory)) ?? []
    }
}
