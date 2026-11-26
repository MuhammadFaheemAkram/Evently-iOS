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
    /// Phase 9B: the server has another page of upcoming events.
    var canLoadMore = false
    var isLoadingMore = false

    var isEmpty: Bool { featured.isEmpty && upcoming.isEmpty }
}

/// Drives the Discover screen.
///
/// Offline-first: it reads cached events from the store immediately, then
/// refreshes from the API and re-reads. Save/unsave and category changes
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
    private let loadMoreUpcoming: LoadMoreUpcomingEventsUseCase

    init(eventRepository: any EventRepository, savedEventRepository: any SavedEventRepository) {
        self.loadMoreUpcoming = LoadMoreUpcomingEventsUseCase(repository: eventRepository)
        self.refreshEvents = RefreshEventsUseCase(repository: eventRepository)
        self.observeFeatured = ObserveFeaturedEventsUseCase(repository: eventRepository)
        self.observeUpcoming = ObserveUpcomingEventsUseCase(repository: eventRepository)
        self.saveEvent = SaveEventUseCase(repository: savedEventRepository)
        self.unsaveEvent = UnsaveEventUseCase(repository: savedEventRepository)
    }

    /// On every appearance re-read the store (cheap) so changes made elsewhere —
    /// saves, or a demo-data reset from Settings — are reflected. The network
    /// refresh runs only once.
    func onAppear() async {
        readFromStore()
        guard !state.hasLoaded else { return }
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

    /// Phase 9B: "Load more". A failure keeps the list and shows a message.
    func loadMore() async {
        guard !state.isLoadingMore else { return }
        state.isLoadingMore = true
        do {
            try await loadMoreUpcoming()
            readFromStore()
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Could not load more events."
        }
        state.isLoadingMore = false
    }

    func selectCategory(_ category: EventCategory?) {
        state.selectedCategory = category
        readFromStore()
    }

    func toggleSave(_ event: Event) async {
        do {
            if event.isSaved {
                try await unsaveEvent(eventId: event.id)
            } else {
                try await saveEvent(eventId: event.id)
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
        state.canLoadMore = loadMoreUpcoming.canLoadMore
    }
}
