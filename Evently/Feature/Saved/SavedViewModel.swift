//
//  SavedViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Explicit UI state for Saved.
struct SavedState: Equatable {
    var isLoading = false
    var events: [Event] = []
    var errorMessage: String?

    var isEmpty: Bool { events.isEmpty }
}

/// Drives the Saved screen — fully offline, reading favorited events from
/// SwiftData and removing them in place.
@MainActor
@Observable
final class SavedViewModel {
    private(set) var state = SavedState()

    private let observeSaved: ObserveSavedEventsUseCase
    private let unsaveEvent: UnsaveEventUseCase

    init(savedEventRepository: any SavedEventRepository) {
        self.observeSaved = ObserveSavedEventsUseCase(repository: savedEventRepository)
        self.unsaveEvent = UnsaveEventUseCase(repository: savedEventRepository)
    }

    func onAppear() {
        reload()
    }

    func remove(_ event: Event) async {
        do {
            try await unsaveEvent(eventId: event.id)
            reload()
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't remove this event."
        }
    }

    private func reload() {
        state.events = (try? observeSaved()) ?? []
    }
}
