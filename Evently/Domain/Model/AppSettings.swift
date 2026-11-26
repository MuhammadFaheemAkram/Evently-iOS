//
//  AppSettings.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// User-selectable appearance. `colorScheme` mapping lives in the design system
/// so the domain stays UI-framework-free.
enum AppTheme: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

/// How far before an event a reminder should fire.
///
/// Phase 9B: the reminder time now lives on the SERVER too (it sends its own
/// reminders, backend Phase 6), which accepts 5 to 1440 minutes. So "At start"
/// (0) is gone, and "5 min" and "2 hours" (one of Android's choices) are new.
enum ReminderLeadTime: Int, CaseIterable, Identifiable, Sendable {
    case fiveMinutes = 5
    case fifteenMinutes = 15
    case thirtyMinutes = 30
    case oneHour = 60
    case twoHours = 120
    case oneDay = 1440

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .fiveMinutes: return "5 min before"
        case .fifteenMinutes: return "15 min before"
        case .thirtyMinutes: return "30 min before"
        case .oneHour: return "1 hour before"
        case .twoHours: return "2 hours before"
        case .oneDay: return "1 day before"
        }
    }

    /// The server may hold any minute count from 5 to 1440 (set by another
    /// client). The picker shows the closest choice; nothing is sent back
    /// unless the user picks one.
    static func nearest(toMinutes minutes: Int) -> ReminderLeadTime {
        allCases.min { abs($0.rawValue - minutes) < abs($1.rawValue - minutes) } ?? .oneHour
    }
}

/// A snapshot of all app settings.
///
/// Phase 9B: two kinds, two homes.
///
///     On the PHONE only           On the SERVER (/settings), copied here
///     theme                       notifications, reminder time, preferred city
///     "how this phone looks"      "what the server does for this user"
struct AppSettings: Equatable, Sendable {
    var theme: AppTheme = .system
    var notificationsEnabled: Bool = true
    var reminderLead: ReminderLeadTime = .oneHour
    var preferredCity: String = ""
}
