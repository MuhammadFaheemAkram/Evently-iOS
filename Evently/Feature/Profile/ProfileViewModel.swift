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

    private let profileRepository: any ProfileRepository
    private let observeProfile: ObserveProfileUseCase
    private let updateProfile: UpdateProfileUseCase
    private let observeTickets: ObserveTicketsUseCase
    private let observeSaved: ObserveSavedEventsUseCase

    init(
        profileRepository: any ProfileRepository,
        ticketRepository: any TicketRepository,
        savedEventRepository: any SavedEventRepository
    ) {
        self.profileRepository = profileRepository
        self.observeProfile = ObserveProfileUseCase(repository: profileRepository)
        self.updateProfile = UpdateProfileUseCase(repository: profileRepository)
        self.observeTickets = ObserveTicketsUseCase(repository: ticketRepository)
        self.observeSaved = ObserveSavedEventsUseCase(repository: savedEventRepository)
    }

    /// The cached profile at once, then `GET /auth/me` (Phase 9A).
    func onAppear() async {
        reload()
        do {
            try await profileRepository.refreshProfile()
        } catch {
            if state.profile == nil {
                state.errorMessage = (error as? AppError)?.errorDescription ?? error.localizedDescription
            }
        }
        reload()
    }

    /// Phase 9A: `PATCH /auth/me`. The email is the login: read-only on the server.
    func save(name: String) async {
        guard var profile = state.profile else { return }
        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await updateProfile(profile)
            reload()
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't save your profile."
        }
    }

    private func reload() {
        state.profile = try? observeProfile()
        state.rsvpCount = (try? observeTickets())?.filter(\.isActive).count ?? 0
        state.savedCount = (try? observeSaved())?.count ?? 0
    }
}
