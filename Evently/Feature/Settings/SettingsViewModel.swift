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
    private let authRepository: AuthRepository
    private let requestAuthorization: RequestNotificationAuthorizationUseCase
    private let refreshDailySummary: RefreshDailySummaryUseCase

    /// Transient confirmation message shown after a maintenance action.
    private(set) var statusMessage: String?

    init(
        settingsRepository: any SettingsRepository,
        authRepository: AuthRepository,
        reminderRepository: any ReminderRepository
    ) {
        self.authRepository = authRepository
        self.observeSettings = ObserveSettingsUseCase(repository: settingsRepository)
        self.updateTheme = UpdateThemeUseCase(repository: settingsRepository)
        self.updateNotifications = UpdateNotificationSettingUseCase(repository: settingsRepository)
        self.updateReminderLead = UpdateReminderLeadUseCase(repository: settingsRepository)
        self.updatePreferredCity = UpdatePreferredCityUseCase(repository: settingsRepository)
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

    /// Phase 9A: replaces "Clear cache" and "Reset demo data". Revokes the
    /// refresh token on the server, forgets the tokens, wipes this phone's
    /// copy and its reminders; the app then shows the login screen.
    private(set) var isLoggingOut = false

    func logOut() async {
        isLoggingOut = true
        await authRepository.logout()
        isLoggingOut = false
    }

    func acknowledgeStatus() { statusMessage = nil }
}
