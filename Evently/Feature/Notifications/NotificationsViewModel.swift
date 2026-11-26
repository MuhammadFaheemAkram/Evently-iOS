//
//  NotificationsViewModel.swift
//  Evently
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation

struct NotificationsState: Equatable {
    var isLoading = true
    var items: [InboxItem] = []
    var errorMessage: String?
}

/// Phase 9B: the Notifications screen, what the server SENT to this user
/// (`GET /me/notifications`), newest first. Online only (see `InboxRepository`).
@MainActor
@Observable
final class NotificationsViewModel {
    private(set) var state = NotificationsState()
    private let inboxRepository: any InboxRepository

    init(inboxRepository: any InboxRepository) {
        self.inboxRepository = inboxRepository
    }

    func refresh() async {
        state.isLoading = true
        state.errorMessage = nil
        do {
            state.items = try await inboxRepository.notifications()
        } catch is CancellationError {
            // The screen closed while loading: nothing to show.
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Could not load notifications."
        }
        state.isLoading = false
    }

    /// "Nov 25, 12:04 PM", in the phone's time zone.
    static func sentAtLabel(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().hour().minute())
    }
}
