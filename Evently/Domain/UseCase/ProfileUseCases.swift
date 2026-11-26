//
//  ProfileUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// The current user profile (created on first access).
@MainActor
struct ObserveProfileUseCase {
    let repository: any ProfileRepository
    /// nil until `GET /auth/me` has been cached (Phase 9A).
    func callAsFunction() throws -> UserProfile? {
        try repository.profile()
    }
}

/// Persist edits to the user profile.
@MainActor
struct UpdateProfileUseCase {
    let repository: any ProfileRepository
    func callAsFunction(_ profile: UserProfile) async throws {
        try await repository.updateProfile(profile)
    }
}
