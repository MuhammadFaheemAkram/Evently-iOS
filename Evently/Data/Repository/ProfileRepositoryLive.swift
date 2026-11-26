//
//  ProfileRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// The logged-in user (Phase 9A): `GET` / `PATCH /auth/me`, cached. The old
/// built-in "Alex Morgan" profile is gone: the profile is whoever logged in.
@MainActor
final class ProfileRepositoryLive: ProfileRepository {
    private let api: EventlyAPI
    private let store: ProfileStore

    init(api: EventlyAPI, store: ProfileStore) {
        self.api = api
        self.store = store
    }

    func profile() throws -> UserProfile? {
        try store.profile().map(ProfileMapper.domain(from:))
    }

    @discardableResult
    func refreshProfile() async throws -> UserProfile {
        try cache(try await api.me())
    }

    /// The email is read-only on the server; name and avatar change.
    func updateProfile(_ profile: UserProfile) async throws {
        let avatar = profile.avatarURL?.absoluteString
        try cache(try await api.updateMe(UpdateMeRequestDTO(
            fullName: profile.name.trimmingCharacters(in: .whitespacesAndNewlines),
            avatarUrl: (avatar?.isEmpty ?? true) ? nil : avatar
        )))
    }

    @discardableResult
    private func cache(_ dto: UserDTO) throws -> UserProfile {
        let entity = try store.findOrCreateProfile(
            default: UserProfileEntity(id: dto.id, name: dto.fullName, email: dto.email, avatarURL: nil)
        )
        let profile = UserProfile(
            id: dto.id,
            name: dto.fullName,
            email: dto.email,
            avatarURL: dto.avatarUrl.flatMap(URL.init(string:))
        )
        ProfileMapper.apply(profile, to: entity)
        try store.save()
        return profile
    }
}
