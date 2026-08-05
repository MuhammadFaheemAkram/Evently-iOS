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
    func callAsFunction() throws -> UserProfile {
        try repository.profile()
    }
}

/// Persist edits to the user profile.
@MainActor
struct UpdateProfileUseCase {
    let repository: any ProfileRepository
    func callAsFunction(_ profile: UserProfile) throws {
        try repository.updateProfile(profile)
    }
}
