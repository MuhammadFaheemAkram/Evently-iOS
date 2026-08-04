//
//  RecentSearchStore.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData access for recent search terms.
@MainActor
final class RecentSearchStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Most-recent-first list of stored search terms.
    func recentSearches(limit: Int = 10) throws -> [RecentSearchEntity] {
        var descriptor = FetchDescriptor<RecentSearchEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        return try context.fetch(descriptor)
    }

    /// Insert a term, or bump its timestamp if it already exists.
    func add(query: String, at date: Date) throws {
        let descriptor = FetchDescriptor<RecentSearchEntity>(
            predicate: #Predicate { $0.query == query }
        )
        if let existing = try context.fetch(descriptor).first {
            existing.createdAt = date
        } else {
            context.insert(RecentSearchEntity(query: query, createdAt: date))
        }
    }

    func clear() throws {
        try context.delete(model: RecentSearchEntity.self)
    }

    func save() throws {
        if context.hasChanges { try context.save() }
    }
}
