//
//  SettingsRepositories.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Reads and updates app settings.
protocol SettingsRepository {
    func settings() -> AppSettings
    func updateTheme(_ theme: AppTheme)
    func updateNotificationsEnabled(_ enabled: Bool)
    func updateReminderLead(_ lead: ReminderLeadTime)
    func updatePreferredCity(_ city: String)
}

/// Maintenance actions exposed on the Settings screen.
protocol DemoDataRepository {
    /// Clear transient cache (recent searches, schedule sessions).
    func clearCache() throws
    /// Wipe everything and re-seed the bundled demo data.
    func resetDemoData() throws
}
