//
//  SearchUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Search events via the API (results are persisted offline by the repository).
@MainActor
struct SearchEventsUseCase {
    let repository: any SearchRepository
    func callAsFunction(query: String) async throws -> [Event] {
        try await repository.search(query: query)
    }
}

/// Current recent search terms, most-recent-first.
@MainActor
struct ObserveRecentSearchesUseCase {
    let repository: any SearchRepository
    func callAsFunction() throws -> [String] {
        try repository.recentSearches()
    }
}

/// Record a search term (bumps its timestamp if already present).
@MainActor
struct AddRecentSearchUseCase {
    let repository: any SearchRepository
    func callAsFunction(_ query: String) throws {
        try repository.addRecentSearch(query)
    }
}

/// Clear all recent search terms.
@MainActor
struct ClearRecentSearchesUseCase {
    let repository: any SearchRepository
    func callAsFunction() throws {
        try repository.clearRecentSearches()
    }
}
