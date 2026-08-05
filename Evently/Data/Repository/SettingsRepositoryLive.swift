//
//  SettingsRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// `SettingsRepository` backed by the shared `SettingsStore`, so a change made
/// on the Settings screen is observed app-wide (e.g. appearance in `RootView`).
@MainActor
final class SettingsRepositoryLive: SettingsRepository {
    private let store: SettingsStore

    init(store: SettingsStore) {
        self.store = store
    }

    func settings() -> AppSettings { store.snapshot }
    func updateTheme(_ theme: AppTheme) { store.setTheme(theme) }
    func updateNotificationsEnabled(_ enabled: Bool) { store.setNotificationsEnabled(enabled) }
    func updateReminderLead(_ lead: ReminderLeadTime) { store.setReminderLead(lead) }
    func updatePreferredCity(_ city: String) { store.setPreferredCity(city) }
}
