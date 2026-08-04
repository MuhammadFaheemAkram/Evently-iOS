//
//  ModelContainerFactory.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// Builds the app's `ModelContainer` from the full entity schema.
///
/// A single place to declare the schema keeps the persistent and in-memory
/// (test/preview) containers identical apart from where they store data.
enum ModelContainerFactory {
    /// Every `@Model` type in the app. Adding an entity here registers it with
    /// SwiftData.
    static let schema = Schema([
        EventEntity.self,
        OrganizerEntity.self,
        TicketEntity.self,
        ScheduleSessionEntity.self,
        RecentSearchEntity.self,
        UserProfileEntity.self
    ])

    /// Production container backed by the on-disk store.
    static func makePersistent() -> ModelContainer {
        make(inMemory: false)
    }

    /// In-memory container for tests and previews — nothing is written to disk.
    static func makeInMemory() -> ModelContainer {
        make(inMemory: true)
    }

    private static func make(inMemory: Bool) -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }
}
