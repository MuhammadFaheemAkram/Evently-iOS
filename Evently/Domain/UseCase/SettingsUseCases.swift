//
//  SettingsUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Current app settings snapshot.
@MainActor
struct ObserveSettingsUseCase {
    let repository: any SettingsRepository
    func callAsFunction() -> AppSettings { repository.settings() }
}

@MainActor
struct UpdateThemeUseCase {
    let repository: any SettingsRepository
    func callAsFunction(_ theme: AppTheme) { repository.updateTheme(theme) }
}

@MainActor
struct UpdateNotificationSettingUseCase {
    let repository: any SettingsRepository
    func callAsFunction(_ enabled: Bool) { repository.updateNotificationsEnabled(enabled) }
}

@MainActor
struct UpdateReminderLeadUseCase {
    let repository: any SettingsRepository
    func callAsFunction(_ lead: ReminderLeadTime) { repository.updateReminderLead(lead) }
}

@MainActor
struct UpdatePreferredCityUseCase {
    let repository: any SettingsRepository
    func callAsFunction(_ city: String) { repository.updatePreferredCity(city) }
}

@MainActor
struct ClearCacheUseCase {
    let repository: any DemoDataRepository
    func callAsFunction() throws { try repository.clearCache() }
}

@MainActor
struct ResetDemoDataUseCase {
    let repository: any DemoDataRepository
    func callAsFunction() throws { try repository.resetDemoData() }
}
