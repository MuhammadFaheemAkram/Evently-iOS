//
//  UserProfileEntity.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData persistence model for the single demo user profile.
@Model
final class UserProfileEntity {
    @Attribute(.unique) var id: String
    var name: String
    var email: String
    var avatarURL: URL?

    init(id: String, name: String, email: String, avatarURL: URL? = nil) {
        self.id = id
        self.name = name
        self.email = email
        self.avatarURL = avatarURL
    }
}
