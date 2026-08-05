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
enum ReminderLeadTime: Int, CaseIterable, Identifiable, Sendable {
    case atStart = 0
    case fifteenMinutes = 15
    case thirtyMinutes = 30
    case oneHour = 60
    case oneDay = 1440

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .atStart: return "At start"
        case .fifteenMinutes: return "15 min before"
        case .thirtyMinutes: return "30 min before"
        case .oneHour: return "1 hour before"
        case .oneDay: return "1 day before"
        }
    }
}

/// A snapshot of all app settings.
struct AppSettings: Equatable, Sendable {
    var theme: AppTheme = .system
    var notificationsEnabled: Bool = true
    var reminderLead: ReminderLeadTime = .oneHour
    var preferredCity: String = ""
}
