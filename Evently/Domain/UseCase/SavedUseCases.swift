//
//  SavedUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Current saved events from the offline store.
@MainActor
struct ObserveSavedEventsUseCase {
    let repository: any SavedEventRepository
    func callAsFunction() throws -> [Event] {
        try repository.savedEvents()
    }
}
