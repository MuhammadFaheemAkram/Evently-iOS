//
//  EventEntity.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData persistence model for an event — the offline source of truth.
///
/// Enum-typed domain fields (category, price) are stored as raw strings for
/// predicate-friendliness; `isSaved` / `isRsvped` capture per-user state that
/// the UI observes and toggles offline.
@Model
final class EventEntity {
    @Attribute(.unique) var id: String
    var title: String
    var eventDescription: String
    var categoryRaw: String
    var organizer: OrganizerEntity?
    var startTime: Date
    var endTime: Date
    var isOnline: Bool
    var venue: String?
    var city: String?
    var bannerURL: URL?
    var attendeeCount: Int
    var priceTypeRaw: String
    var isFeatured: Bool
    var isSaved: Bool
    var isRsvped: Bool
    // Phase 9A (new properties need defaults: SwiftData then migrates an
    // existing store by itself).
    var seatsLeft: Int = 0
    var address: String? = nil
    /// The ticket types on sale: a Codable array stored as one attribute.
    var ticketOptions: [TicketOption] = []
    /// True once `GET /events/{id}` filled description, address and ticket
    /// types. A list response must not blank those (see `EventUpsert`).
    var hasDetails: Bool = false

    init(
        id: String,
        title: String,
        eventDescription: String,
        categoryRaw: String,
        organizer: OrganizerEntity? = nil,
        startTime: Date,
        endTime: Date,
        isOnline: Bool,
        venue: String? = nil,
        city: String? = nil,
        bannerURL: URL? = nil,
        attendeeCount: Int = 0,
        priceTypeRaw: String,
        isFeatured: Bool = false,
        isSaved: Bool = false,
        isRsvped: Bool = false
    ) {
        self.id = id
        self.title = title
        self.eventDescription = eventDescription
        self.categoryRaw = categoryRaw
        self.organizer = organizer
        self.startTime = startTime
        self.endTime = endTime
        self.isOnline = isOnline
        self.venue = venue
        self.city = city
        self.bannerURL = bannerURL
        self.attendeeCount = attendeeCount
        self.priceTypeRaw = priceTypeRaw
        self.isFeatured = isFeatured
        self.isSaved = isSaved
        self.isRsvped = isRsvped
    }
}
