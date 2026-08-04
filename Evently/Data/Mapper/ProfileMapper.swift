//
//  ProfileMapper.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Translates between the profile's persistence (`UserProfileEntity`) and
/// domain (`UserProfile`) representations.
enum ProfileMapper {
    static func domain(from entity: UserProfileEntity) -> UserProfile {
        UserProfile(
            id: entity.id,
            name: entity.name,
            email: entity.email,
            avatarURL: entity.avatarURL
        )
    }

    static func apply(_ profile: UserProfile, to entity: UserProfileEntity) {
        entity.name = profile.name
        entity.email = profile.email
        entity.avatarURL = profile.avatarURL
    }
}
