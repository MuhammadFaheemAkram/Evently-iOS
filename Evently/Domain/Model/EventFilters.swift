//
//  EventFilters.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Relative date buckets for the search filter sheet.
enum DateRangeFilter: String, CaseIterable, Identifiable, Sendable {
    case any
    case today
    case thisWeek
    case thisMonth

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .any: return "Any time"
        case .today: return "Today"
        case .thisWeek: return "This week"
        case .thisMonth: return "This month"
        }
    }
}

/// RSVP status filter for the search filter sheet.
enum RsvpStatusFilter: String, CaseIterable, Identifiable, Sendable {
    case any
    case going
    case notGoing

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .any: return "Any"
        case .going: return "Going"
        case .notGoing: return "Not going"
        }
    }
}

/// The set of filters applied to a search. A plain, `Sendable` value type with a
/// pure `matches(_:now:)` predicate, so filtering is trivial to unit test.
struct EventFilters: Equatable, Sendable {
    var category: EventCategory?
    var dateRange: DateRangeFilter = .any
    var priceType: PriceType?
    var isOnline: Bool?
    var rsvpStatus: RsvpStatusFilter = .any

    /// True when any filter is narrowing the results.
    var isActive: Bool {
        category != nil
            || dateRange != .any
            || priceType != nil
            || isOnline != nil
            || rsvpStatus != .any
    }

    /// Count of active filters — drives the badge on the filter button.
    var activeCount: Int {
        var count = 0
        if category != nil { count += 1 }
        if dateRange != .any { count += 1 }
        if priceType != nil { count += 1 }
        if isOnline != nil { count += 1 }
        if rsvpStatus != .any { count += 1 }
        return count
    }

    /// Whether `event` passes every active filter, evaluated relative to `now`.
    func matches(_ event: Event, now: Date, calendar: Calendar = .current) -> Bool {
        if let category, event.category != category { return false }
        if let priceType, event.priceType != priceType { return false }
        if let isOnline, event.location.isOnline != isOnline { return false }

        switch rsvpStatus {
        case .any: break
        case .going: if !event.isRsvped { return false }
        case .notGoing: if event.isRsvped { return false }
        }

        switch dateRange {
        case .any:
            break
        case .today:
            if !calendar.isDate(event.startTime, inSameDayAs: now) { return false }
        case .thisWeek:
            if !calendar.isDate(event.startTime, equalTo: now, toGranularity: .weekOfYear) { return false }
        case .thisMonth:
            if !calendar.isDate(event.startTime, equalTo: now, toGranularity: .month) { return false }
        }

        return true
    }
}
