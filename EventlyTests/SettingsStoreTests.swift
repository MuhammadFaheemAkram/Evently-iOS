//
//  SettingsStoreTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("SettingsStore", .serialized)
struct SettingsStoreTests {

    private func makeDefaults() -> UserDefaults {
        UserDefaults(suiteName: "evently.tests.\(UUID().uuidString)")!
    }

    @Test("Defaults are sensible on a fresh store")
    func defaults() {
        let store = SettingsStore(defaults: makeDefaults())
        #expect(store.theme == .system)
        #expect(store.notificationsEnabled == true)
        #expect(store.reminderLead == .oneHour)
        #expect(store.preferredCity.isEmpty)
    }

    @Test("Setters update values and persist across store instances")
    func persistence() {
        let defaults = makeDefaults()
        let store = SettingsStore(defaults: defaults)

        store.setTheme(.dark)
        store.setNotificationsEnabled(false)
        store.setReminderLead(.fifteenMinutes)
        store.setPreferredCity("Berlin")

        #expect(store.theme == .dark)
        #expect(store.snapshot.preferredCity == "Berlin")

        // A new store reading the same defaults sees the persisted values.
        let reloaded = SettingsStore(defaults: defaults)
        #expect(reloaded.theme == .dark)
        #expect(reloaded.notificationsEnabled == false)
        #expect(reloaded.reminderLead == .fifteenMinutes)
        #expect(reloaded.preferredCity == "Berlin")
    }
}
