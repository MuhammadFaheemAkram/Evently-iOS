//
//  SessionUseCases.swift
//  Evently
//
//  Created by BitFuse on 26/11/2026.
//

import Foundation

/// Phase 9A: login, sign-up and logout (ported from SpendWise iOS 8A).
///
/// PRIVACY RULE: the local store belongs to ONE user. It's wiped on logout
/// and again on every login (the previous session may have ended by token
/// expiry, without a logout), together with the reminders scheduled on this
/// phone, so a second person never sees the first person's tickets.
@MainActor
final class AuthRepository {
    private let api: EventlyAPI
    private let session: AuthSession
    private let maintenanceStore: MaintenanceStore
    private let settingsRepository: any SettingsRepository
    private let notificationScheduler: any NotificationScheduler

    init(
        api: EventlyAPI,
        session: AuthSession,
        maintenanceStore: MaintenanceStore,
        settingsRepository: any SettingsRepository,
        notificationScheduler: any NotificationScheduler
    ) {
        self.api = api
        self.session = session
        self.maintenanceStore = maintenanceStore
        self.settingsRepository = settingsRepository
        self.notificationScheduler = notificationScheduler
    }

    func login(email: String, password: String) async throws {
        let response = try await api.login(email: email.trimmingCharacters(in: .whitespaces).lowercased(), password: password)
        await clearLocalData()
        // Last: this flips the app from the login screen to the tabs.
        session.update(AuthTokens(accessToken: response.accessToken, refreshToken: response.refreshToken))
    }

    /// The phone's time zone is sent: the server writes its notification
    /// texts ("Mon 07 Dec, 18:00") in the user's zone.
    func register(fullName: String, email: String, password: String) async throws {
        _ = try await api.register(RegisterRequestDTO(
            email: email.trimmingCharacters(in: .whitespaces).lowercased(),
            password: password,
            fullName: fullName.trimmingCharacters(in: .whitespaces),
            timeZone: TimeZone.current.identifier
        ))
        try await login(email: email, password: password)
    }

    /// Never fails from the user's point of view: offline, the phone logs out
    /// anyway (the refresh token would expire on its own).
    func logout() async {
        if let refreshToken = session.tokens?.refreshToken {
            try? await api.logout(refreshToken: refreshToken) // revoked: never usable again
        }
        session.signOut()
        await clearLocalData()
    }

    private func clearLocalData() async {
        for eventId in await notificationScheduler.pendingReminderEventIds() {
            await notificationScheduler.cancelEventReminder(eventId: eventId)
        }
        await notificationScheduler.cancelDailySummary()
        try? maintenanceStore.deleteAll()
        // Phase 9B: notifications, reminder time and city are the user's
        // (the theme is the phone's and stays).
        settingsRepository.clearAccountSettings()
    }
}

/// Phase 9A: what the app downloads when it opens logged in: the profile,
/// then saved events and tickets (a ticket shows the user's name from the
/// profile). Saved and tickets go together (`async let`).
///
/// Phase 9B: the account settings go with them. The reminders THIS phone
/// schedules use the reminder time, so it must be the account's from the
/// start, not only after the Settings screen was opened. (Android loads them
/// when Settings opens; it has no local reminders that need them earlier.)
/// The profile refresh also sends the phone's time zone when needed.
///
/// Events are NOT here: Discover, the first screen, refreshes them itself
/// when it appears. With them here too, every launch sent `GET /events`
/// four times (seen in the server log during the simulator check).
@MainActor
struct RefreshAccountDataUseCase {
    let profile: any ProfileRepository
    let saved: any SavedEventRepository
    let tickets: any TicketRepository
    let settings: any SettingsRepository

    func callAsFunction() async throws {
        try await profile.refreshProfile()
        async let savedDone: Void = saved.refreshSavedEvents()
        async let ticketsDone: Void = tickets.refreshTickets()
        async let settingsDone: Void = settings.refreshSettings()
        _ = try await (savedDone, ticketsDone, settingsDone)
    }
}
