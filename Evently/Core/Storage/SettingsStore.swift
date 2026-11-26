//
//  SettingsStore.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Observable, `UserDefaults`-backed store for app settings.
///
/// Views never touch `UserDefaults` directly (per `00-CONVENTIONS.md` §1); they
/// observe this store. Writes go through explicit `set…` methods that persist,
/// so the properties can stay `private(set)` and observation stays clean.
@MainActor
@Observable
final class SettingsStore {
    private enum Keys {
        static let theme = "settings.theme"
        static let notificationsEnabled = "settings.notificationsEnabled"
        static let reminderLead = "settings.reminderLead"
        static let preferredCity = "settings.preferredCity"
    }

    private let defaults: UserDefaults

    private(set) var theme: AppTheme
    private(set) var notificationsEnabled: Bool
    private(set) var reminderLead: ReminderLeadTime
    private(set) var preferredCity: String

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.theme = defaults.string(forKey: Keys.theme).flatMap(AppTheme.init) ?? .system
        self.notificationsEnabled = defaults.object(forKey: Keys.notificationsEnabled) as? Bool ?? true
        // `integer(forKey:)` returns 0 for a missing key (which is a valid raw
        // value), so fall back only when the key was never written.
        if defaults.object(forKey: Keys.reminderLead) != nil,
           let lead = ReminderLeadTime(rawValue: defaults.integer(forKey: Keys.reminderLead)) {
            self.reminderLead = lead
        } else {
            self.reminderLead = .oneHour
        }
        self.preferredCity = defaults.string(forKey: Keys.preferredCity) ?? ""
    }

    /// Immutable snapshot for callers that just want the current values.
    var snapshot: AppSettings {
        AppSettings(
            theme: theme,
            notificationsEnabled: notificationsEnabled,
            reminderLead: reminderLead,
            preferredCity: preferredCity
        )
    }

    func setTheme(_ theme: AppTheme) {
        self.theme = theme
        defaults.set(theme.rawValue, forKey: Keys.theme)
    }

    func setNotificationsEnabled(_ enabled: Bool) {
        notificationsEnabled = enabled
        defaults.set(enabled, forKey: Keys.notificationsEnabled)
    }

    func setReminderLead(_ lead: ReminderLeadTime) {
        reminderLead = lead
        defaults.set(lead.rawValue, forKey: Keys.reminderLead)
    }

    func setPreferredCity(_ city: String) {
        preferredCity = city
        defaults.set(city, forKey: Keys.preferredCity)
    }

    /// Phase 9B: the server's copy of the ACCOUNT settings, saved at once.
    func applyAccountSettings(notificationsEnabled: Bool, reminderLead: ReminderLeadTime, preferredCity: String) {
        setNotificationsEnabled(notificationsEnabled)
        setReminderLead(reminderLead)
        setPreferredCity(preferredCity)
    }

    /// Phase 9B: at login and logout. The account settings belong to the
    /// user who left; the theme belongs to the PHONE and stays.
    func clearAccountSettings() {
        for key in [Keys.notificationsEnabled, Keys.reminderLead, Keys.preferredCity] {
            defaults.removeObject(forKey: key)
        }
        notificationsEnabled = true
        reminderLead = .oneHour
        preferredCity = ""
    }
}
