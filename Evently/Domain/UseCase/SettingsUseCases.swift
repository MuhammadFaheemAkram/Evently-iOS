//
//  SettingsUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Current app settings snapshot.
struct ObserveSettingsUseCase {
    let repository: any SettingsRepository
    func callAsFunction() -> AppSettings { repository.settings() }
}

struct UpdateThemeUseCase {
    let repository: any SettingsRepository
    func callAsFunction(_ theme: AppTheme) { repository.updateTheme(theme) }
}

/// Phase 9B: the account settings from the server.
struct RefreshSettingsUseCase {
    let repository: any SettingsRepository
    func callAsFunction() async throws { try await repository.refreshSettings() }
}

struct UpdateNotificationSettingUseCase {
    let repository: any SettingsRepository
    func callAsFunction(_ enabled: Bool) async throws { try await repository.updateNotificationsEnabled(enabled) }
}

struct UpdateReminderLeadUseCase {
    let repository: any SettingsRepository
    func callAsFunction(_ lead: ReminderLeadTime) async throws { try await repository.updateReminderLead(lead) }
}

struct UpdatePreferredCityUseCase {
    let repository: any SettingsRepository
    func callAsFunction(_ city: String) async throws { try await repository.updatePreferredCity(city) }
}
