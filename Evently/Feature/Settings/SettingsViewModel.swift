//
//  SettingsViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Drives the Settings screen. Reads/writes settings through the repository
/// (which is backed by the shared `SettingsStore`, so appearance changes are
/// observed app-wide) and performs cache/reset maintenance.
@MainActor
@Observable
final class SettingsViewModel {
    private let observeSettings: ObserveSettingsUseCase
    private let updateTheme: UpdateThemeUseCase
    private let updateNotifications: UpdateNotificationSettingUseCase
    private let updateReminderLead: UpdateReminderLeadUseCase
    private let updatePreferredCity: UpdatePreferredCityUseCase
    private let clearCacheUseCase: ClearCacheUseCase
    private let resetDemoDataUseCase: ResetDemoDataUseCase
    private let requestAuthorization: RequestNotificationAuthorizationUseCase
    private let refreshDailySummary: RefreshDailySummaryUseCase

    /// Transient confirmation message shown after a maintenance action.
    private(set) var statusMessage: String?

    init(
        settingsRepository: any SettingsRepository,
        demoDataRepository: any DemoDataRepository,
        reminderRepository: any ReminderRepository
    ) {
        self.observeSettings = ObserveSettingsUseCase(repository: settingsRepository)
        self.updateTheme = UpdateThemeUseCase(repository: settingsRepository)
        self.updateNotifications = UpdateNotificationSettingUseCase(repository: settingsRepository)
        self.updateReminderLead = UpdateReminderLeadUseCase(repository: settingsRepository)
        self.updatePreferredCity = UpdatePreferredCityUseCase(repository: settingsRepository)
        self.clearCacheUseCase = ClearCacheUseCase(repository: demoDataRepository)
        self.resetDemoDataUseCase = ResetDemoDataUseCase(repository: demoDataRepository)
        self.requestAuthorization = RequestNotificationAuthorizationUseCase(repository: reminderRepository)
        self.refreshDailySummary = RefreshDailySummaryUseCase(repository: reminderRepository)
    }

    var settings: AppSettings { observeSettings() }

    var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    func setTheme(_ theme: AppTheme) { updateTheme(theme) }

    func setNotificationsEnabled(_ enabled: Bool) {
        updateNotifications(enabled)
        Task {
            if enabled { _ = await requestAuthorization() }
            // Schedule or cancel the daily summary to match the new setting.
            await refreshDailySummary()
        }
    }

    func setReminderLead(_ lead: ReminderLeadTime) { updateReminderLead(lead) }
    func setPreferredCity(_ city: String) { updatePreferredCity(city) }

    func clearCache() {
        do {
            try clearCacheUseCase()
            statusMessage = "Cache cleared."
        } catch {
            statusMessage = "Couldn't clear the cache."
        }
    }

    func resetDemoData() {
        do {
            try resetDemoDataUseCase()
            statusMessage = "Demo data reset."
        } catch {
            statusMessage = "Couldn't reset demo data."
        }
    }

    func acknowledgeStatus() { statusMessage = nil }
}
