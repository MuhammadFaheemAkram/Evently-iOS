//
//  SettingsRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// `SettingsRepository` backed by the shared `SettingsStore`, so a change made
/// on the Settings screen is observed app-wide (e.g. appearance in `RootView`).
///
/// Phase 9B: notifications, reminder time and city are synced with
/// `/settings`. The server needs them: it decides whether to send a
/// notification and WHEN to send a reminder (backend Phases 6-7); changing
/// the reminder time even moves the reminders it already queued.
///
/// Written online, as everywhere: PATCH first, then save the server's answer.
/// Offline, the change fails with a message and nothing changes here.
final class SettingsRepositoryLive: SettingsRepository {
    private let api: EventlyAPI
    private let store: SettingsStore

    init(api: EventlyAPI, store: SettingsStore) {
        self.api = api
        self.store = store
    }

    func settings() -> AppSettings { store.snapshot }

    /// The theme is the phone's: no request.
    func updateTheme(_ theme: AppTheme) { store.setTheme(theme) }

    func refreshSettings() async throws {
        save(try await api.settings())
    }

    func updateNotificationsEnabled(_ enabled: Bool) async throws {
        save(try await api.updateSettings(.notificationsEnabled(enabled)))
    }

    func updateReminderLead(_ lead: ReminderLeadTime) async throws {
        save(try await api.updateSettings(.reminderMinutesBefore(lead.rawValue)))
    }

    func updatePreferredCity(_ city: String) async throws {
        let trimmed = city.trimmingCharacters(in: .whitespacesAndNewlines)
        save(try await api.updateSettings(.preferredCity(trimmed.isEmpty ? nil : trimmed)))
    }

    func clearAccountSettings() {
        store.clearAccountSettings()
    }

    private func save(_ dto: SettingsDTO) {
        store.applyAccountSettings(
            notificationsEnabled: dto.notificationsEnabled,
            reminderLead: .nearest(toMinutes: dto.reminderMinutesBefore),
            preferredCity: dto.preferredCity ?? ""
        )
    }
}
