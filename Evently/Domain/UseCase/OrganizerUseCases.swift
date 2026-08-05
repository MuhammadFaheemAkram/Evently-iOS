//
//  OrganizerUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Events hosted by an organizer (from the offline store).
/// (`GetOrganizerUseCase` lives in `EventDetailSupportUseCases.swift`.)
@MainActor
struct ObserveOrganizerEventsUseCase {
    let repository: any OrganizerRepository
    func callAsFunction(organizerId: String) throws -> [Event] {
        try repository.events(forOrganizer: organizerId)
    }
}
