//
//  ProfileStore.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData access for the single demo user profile.
@MainActor
final class ProfileStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func profile() throws -> UserProfileEntity? {
        try context.fetch(FetchDescriptor<UserProfileEntity>()).first
    }

    /// Fetch the profile, creating the default one if none exists yet.
    func findOrCreateProfile(default defaultProfile: UserProfileEntity) throws -> UserProfileEntity {
        if let existing = try profile() { return existing }
        context.insert(defaultProfile)
        return defaultProfile
    }

    func save() throws {
        if context.hasChanges { try context.save() }
    }
}
