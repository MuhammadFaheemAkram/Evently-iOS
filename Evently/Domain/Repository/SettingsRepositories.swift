//
//  SettingsRepositories.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Reads and updates app settings.
///
/// Phase 9B: the theme stays on the phone (instant, no request). The other
/// three are the ACCOUNT's: written on the server first (`PATCH /settings`,
/// one field per request), then the server's answer is copied here.
protocol SettingsRepository: Sendable {
    func settings() -> AppSettings
    func updateTheme(_ theme: AppTheme)

    /// `GET /settings` into the local copy.
    func refreshSettings() async throws
    func updateNotificationsEnabled(_ enabled: Bool) async throws
    func updateReminderLead(_ lead: ReminderLeadTime) async throws
    /// An empty city CLEARS it on the server (it's optional there).
    func updatePreferredCity(_ city: String) async throws
    /// At login and logout: forget the previous user's account settings.
    func clearAccountSettings()
}
