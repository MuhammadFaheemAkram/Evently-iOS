//
//  SearchViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Explicit UI state for Search.
struct SearchState: Equatable {
    var query = ""
    var results: [Event] = []
    var recentSearches: [String] = []
    var filters = EventFilters()
    var isSearching = false
    var hasSearched = false
    var errorMessage: String?

    /// Show the recent-searches view when the user hasn't searched yet.
    var showsRecents: Bool {
        query.trimmingCharacters(in: .whitespaces).isEmpty && !filters.isActive
    }
}

/// Drives the Search screen.
///
/// Typing is debounced with a cancellable `Task` (structured concurrency rather
/// than Combine, which keeps it clean under Swift 6 strict concurrency and easy
/// to test by injecting a zero interval). The core `performSearch` is directly
/// unit-testable, independent of the debounce.
@MainActor
@Observable
final class SearchViewModel {
    private(set) var state = SearchState()

    private let searchEvents: SearchEventsUseCase
    private let observeRecent: ObserveRecentSearchesUseCase
    private let addRecent: AddRecentSearchUseCase
    private let clearRecent: ClearRecentSearchesUseCase
    private let saveEvent: SaveEventUseCase
    private let unsaveEvent: UnsaveEventUseCase
    private let now: () -> Date

    private let debounceInterval: Duration
    private var debounceTask: Task<Void, Never>?

    init(
        searchRepository: any SearchRepository,
        savedEventRepository: any SavedEventRepository,
        clock: any Clock,
        debounceInterval: Duration = .milliseconds(300)
    ) {
        self.searchEvents = SearchEventsUseCase(repository: searchRepository)
        self.observeRecent = ObserveRecentSearchesUseCase(repository: searchRepository)
        self.addRecent = AddRecentSearchUseCase(repository: searchRepository)
        self.clearRecent = ClearRecentSearchesUseCase(repository: searchRepository)
        self.saveEvent = SaveEventUseCase(repository: savedEventRepository)
        self.unsaveEvent = UnsaveEventUseCase(repository: savedEventRepository)
        self.now = { clock.now }
        self.debounceInterval = debounceInterval
    }

    func onAppear() {
        loadRecents()
    }

    /// Called on every keystroke — debounced before it hits the API.
    func queryChanged(_ text: String) {
        state.query = text
        debounceTask?.cancel()

        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            state.results = []
            state.hasSearched = false
            return
        }

        debounceTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: debounceInterval)
            if Task.isCancelled { return }
            await performSearch()
        }
    }

    /// Explicit submit (return key or tapping a recent term): record the term and
    /// search immediately.
    func submit() async {
        let trimmed = state.query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        debounceTask?.cancel()
        try? addRecent(trimmed)
        loadRecents()
        await performSearch()
    }

    func selectRecent(_ term: String) async {
        state.query = term
        await submit()
    }

    func clearRecents() {
        try? clearRecent()
        loadRecents()
    }

    func applyFilters(_ filters: EventFilters) {
        state.filters = filters
        Task { await performSearch() }
    }

    func toggleSave(_ event: Event) async {
        do {
            if event.isSaved {
                try await unsaveEvent(eventId: event.id)
            } else {
                try await saveEvent(eventId: event.id)
            }
            if let index = state.results.firstIndex(where: { $0.id == event.id }) {
                state.results[index].isSaved.toggle()
            }
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't update saved events."
        }
    }

    /// Runs the query against the API and applies the active filters locally.
    func performSearch() async {
        let trimmed = state.query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            state.results = []
            state.hasSearched = false
            return
        }

        state.isSearching = true
        state.errorMessage = nil
        do {
            let matches = try await searchEvents(query: trimmed)
            let reference = now()
            state.results = matches.filter { state.filters.matches($0, now: reference) }
            state.hasSearched = true
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription
                ?? "We couldn't complete that search."
        }
        state.isSearching = false
    }

    private func loadRecents() {
        state.recentSearches = (try? observeRecent()) ?? []
    }
}
