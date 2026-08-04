//
//  ProfileRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Fully-offline `ProfileRepository`. There is a single demo profile; it is
/// created on first access and edited from the Profile screen.
@MainActor
final class ProfileRepositoryLive: ProfileRepository {
    private let store: ProfileStore

    /// The demo profile seeded when the app first runs.
    static let defaultProfile = UserProfile(
        id: "user-1",
        name: "Alex Morgan",
        email: "alex.morgan@example.com",
        avatarURL: URL(string: "https://i.pravatar.cc/200?u=user-1")
    )

    init(store: ProfileStore) {
        self.store = store
    }

    func profile() throws -> UserProfile {
        let entity = try store.findOrCreateProfile(
            default: UserProfileEntity(
                id: Self.defaultProfile.id,
                name: Self.defaultProfile.name,
                email: Self.defaultProfile.email,
                avatarURL: Self.defaultProfile.avatarURL
            )
        )
        try store.save()
        return ProfileMapper.domain(from: entity)
    }

    func updateProfile(_ profile: UserProfile) throws {
        let entity = try store.findOrCreateProfile(
            default: UserProfileEntity(
                id: profile.id,
                name: profile.name,
                email: profile.email,
                avatarURL: profile.avatarURL
            )
        )
        ProfileMapper.apply(profile, to: entity)
        try store.save()
    }
}
