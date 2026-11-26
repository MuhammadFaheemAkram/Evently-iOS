//
//  SettingsViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Drives the Settings screen. Reads/writes settings through the repository
/// (which is backed by the shared `SettingsStore`, so appearance changes are
/// observed app-wide).
///
/// Phase 9B: notifications, reminder time and city are saved on the SERVER.
/// Each change is one request, so the controls show the user's choice while
/// it travels (`pending…`), then the server's answer (or the old value and a
/// message, when it failed).
@MainActor
@Observable
final class SettingsViewModel {
    /// The server's limit for the city.
    static let maxCityLength = 100

    private let observeSettings: ObserveSettingsUseCase
    private let updateTheme: UpdateThemeUseCase
    private let refreshSettings: RefreshSettingsUseCase
    private let updateNotifications: UpdateNotificationSettingUseCase
    private let updateReminderLead: UpdateReminderLeadUseCase
    private let updatePreferredCity: UpdatePreferredCityUseCase
    private let authRepository: AuthRepository
    private let requestAuthorization: RequestNotificationAuthorizationUseCase
    private let refreshDailySummary: RefreshDailySummaryUseCase

    /// Transient confirmation message ("Preferred city updated").
    private(set) var statusMessage: String?
    /// Phase 9B: a change the server refused or couldn't receive.
    private(set) var errorMessage: String?

    /// Phase 9B: the user's choice while its PATCH is on the way.
    private var pendingNotificationsEnabled: Bool?
    private var pendingReminderLead: ReminderLeadTime?

    /// Phase 9B: the city text field. It follows the server's value (which
    /// arrives a moment after the screen opens) until the user starts typing.
    private(set) var cityDraft = ""
    private var isCityEdited = false
    private(set) var isSavingCity = false

    init(
        settingsRepository: any SettingsRepository,
        authRepository: AuthRepository,
        reminderRepository: any ReminderRepository
    ) {
        self.authRepository = authRepository
        self.observeSettings = ObserveSettingsUseCase(repository: settingsRepository)
        self.updateTheme = UpdateThemeUseCase(repository: settingsRepository)
        self.refreshSettings = RefreshSettingsUseCase(repository: settingsRepository)
        self.updateNotifications = UpdateNotificationSettingUseCase(repository: settingsRepository)
        self.updateReminderLead = UpdateReminderLeadUseCase(repository: settingsRepository)
        self.updatePreferredCity = UpdatePreferredCityUseCase(repository: settingsRepository)
        self.requestAuthorization = RequestNotificationAuthorizationUseCase(repository: reminderRepository)
        self.refreshDailySummary = RefreshDailySummaryUseCase(repository: reminderRepository)
        self.cityDraft = settingsRepository.settings().preferredCity
    }

    var settings: AppSettings { observeSettings() }

    /// What the toggle and picker show.
    var notificationsEnabled: Bool { pendingNotificationsEnabled ?? settings.notificationsEnabled }
    var reminderLead: ReminderLeadTime { pendingReminderLead ?? settings.reminderLead }

    var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    /// Phase 9B: the account settings from the server.
    func onAppear() async {
        do {
            try await refreshSettings()
        } catch {
            errorMessage = message(for: error, fallback: "Could not load your settings.")
        }
        if !isCityEdited { cityDraft = settings.preferredCity }
    }

    func setTheme(_ theme: AppTheme) { updateTheme(theme) }

    func setNotificationsEnabled(_ enabled: Bool) async {
        pendingNotificationsEnabled = enabled
        defer { pendingNotificationsEnabled = nil }
        do {
            try await updateNotifications(enabled)
        } catch {
            errorMessage = message(for: error, fallback: "Could not update notifications.")
            return
        }
        if enabled { _ = await requestAuthorization() }
        // Schedule or cancel the daily summary to match the new setting.
        await refreshDailySummary()
    }

    func setReminderLead(_ lead: ReminderLeadTime) async {
        pendingReminderLead = lead
        defer { pendingReminderLead = nil }
        do {
            try await updateReminderLead(lead)
        } catch {
            errorMessage = message(for: error, fallback: "Could not update the reminder time.")
        }
    }

    // MARK: - City (saved on submit, not on every keystroke)

    func editCity(_ text: String) {
        cityDraft = text
        isCityEdited = true
    }

    var cityError: String? {
        trimmedCity.count > Self.maxCityLength ? "Use at most \(Self.maxCityLength) characters." : nil
    }

    var canSaveCity: Bool {
        trimmedCity != settings.preferredCity && cityError == nil && !isSavingCity
    }

    func saveCity() async {
        guard canSaveCity else { return }
        let city = trimmedCity
        isSavingCity = true
        defer { isSavingCity = false }
        do {
            try await updatePreferredCity(city)
            isCityEdited = false
            cityDraft = settings.preferredCity
            statusMessage = city.isEmpty ? "Preferred city cleared." : "Preferred city updated."
        } catch {
            errorMessage = message(for: error, fallback: "Could not update the preferred city.")
        }
    }

    private var trimmedCity: String {
        cityDraft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Account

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
    func acknowledgeError() { errorMessage = nil }

    private func message(for error: Error, fallback: String) -> String {
        (error as? AppError)?.errorDescription ?? fallback
    }
}
