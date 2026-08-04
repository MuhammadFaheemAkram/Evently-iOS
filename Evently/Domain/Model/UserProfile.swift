//
//  UserProfile.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// The signed-in user. There is a single demo profile in this app; it is
/// editable from the Profile screen.
struct UserProfile: Identifiable, Sendable, Equatable, Hashable {
    let id: String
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
