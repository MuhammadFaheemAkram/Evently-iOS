//
//  EventLocation.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Where an event takes place. An online event has no venue/city; an in-person
/// event carries both.
struct EventLocation: Sendable, Equatable, Hashable {
    let isOnline: Bool
    let venue: String?
    let city: String?

    init(isOnline: Bool, venue: String? = nil, city: String? = nil) {
        self.isOnline = isOnline
        self.venue = venue
        self.city = city
    }

    /// A short, presentable label, e.g. "Online", "Moscone Center · San Francisco".
    var displayLabel: String {
        if isOnline { return "Online" }
        switch (venue, city) {
        case let (venue?, city?): return "\(venue) · \(city)"
        case let (venue?, nil): return venue
        case let (nil, city?): return city
        case (nil, nil): return "In person"
        }
    }
}
