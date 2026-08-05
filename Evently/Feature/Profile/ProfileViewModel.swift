//
//  ProfileViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Explicit UI state for the Profile screen.
struct ProfileState: Equatable {
    var profile: UserProfile?
    var rsvpCount = 0
    var savedCount = 0
    var errorMessage: String?
}

/// Drives the Profile screen: shows the user, their RSVP and saved counts, and
/// persists edits.
@MainActor
@Observable
final class ProfileViewModel {
    private(set) var state = ProfileState()

    private let observeProfile: ObserveProfileUseCase
    private let updateProfile: UpdateProfileUseCase
    private let observeTickets: ObserveTicketsUseCase
    private let observeSaved: ObserveSavedEventsUseCase

    init(
        profileRepository: any ProfileRepository,
        ticketRepository: any TicketRepository,
        savedEventRepository: any SavedEventRepository
    ) {
        self.observeProfile = ObserveProfileUseCase(repository: profileRepository)
        self.updateProfile = UpdateProfileUseCase(repository: profileRepository)
        self.observeTickets = ObserveTicketsUseCase(repository: ticketRepository)
        self.observeSaved = ObserveSavedEventsUseCase(repository: savedEventRepository)
    }

    func onAppear() {
        reload()
    }

    func save(name: String, email: String) {
        guard var profile = state.profile else { return }
        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try updateProfile(profile)
            reload()
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't save your profile."
        }
    }

    private func reload() {
        state.profile = try? observeProfile()
        state.rsvpCount = (try? observeTickets())?.count ?? 0
        state.savedCount = (try? observeSaved())?.count ?? 0
    }
}
