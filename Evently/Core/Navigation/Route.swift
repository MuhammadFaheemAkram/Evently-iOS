//
//  Route.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Type-safe navigation destinations pushed onto a tab's `NavigationStack`.
///
/// Using a `Hashable` enum (instead of stringly-typed navigation) lets
/// `navigationDestination(for:)` resolve each screen exhaustively and keeps the
/// navigation graph refactor-safe.
enum Route: Hashable, Sendable {
    case eventDetail(eventId: String)
    case rsvp(eventId: String)
    case organizer(organizerId: String)
    case schedule(eventId: String)
    case settings
    /// Phase 9B: what the server sent (`GET /me/notifications`).
    case notifications
}
