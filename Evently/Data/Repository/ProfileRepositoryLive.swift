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

    private let timeZoneSync: TimeZoneSync
    /// The phone's zone; tests pass a fixed one.
    private let phoneZone: () -> String

    init(api: EventlyAPI, store: ProfileStore, phoneZone: @escaping () -> String = { TimeZone.current.identifier }) {
        self.api = api
        self.store = store
        self.timeZoneSync = TimeZoneSync(api: api)
        self.phoneZone = phoneZone
    }

    func profile() throws -> UserProfile? {
        try store.profile().map(ProfileMapper.domain(from:))
    }

    /// Phase 9B: also sends the phone's time zone when the server's differs.
    @discardableResult
    func refreshProfile() async throws -> UserProfile {
        let user = try await api.me()
        // Quietly: the profile must not fail to load because of this.
        let synced = (try? await timeZoneSync.syncIfNeeded(user, phoneZone: phoneZone())) ?? user
        return try cache(synced)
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
