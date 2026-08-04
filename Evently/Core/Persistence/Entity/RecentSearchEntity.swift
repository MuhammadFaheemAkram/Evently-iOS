//
//  RecentSearchEntity.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData persistence model for a recent search term.
///
/// `query` is unique so searching the same term again updates its timestamp
/// instead of creating a duplicate row.
@Model
final class RecentSearchEntity {
    @Attribute(.unique) var query: String
    var createdAt: Date

    init(query: String, createdAt: Date) {
        self.query = query
        self.createdAt = createdAt
    }
}
