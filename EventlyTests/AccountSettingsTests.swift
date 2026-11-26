//
//  AccountSettingsTests.swift
//  EventlyTests
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation
import Testing
@testable import Evently

/// Phase 9B: notifications, reminder time and city on the server
/// (`/settings`), and the phone's time zone on the profile.
@MainActor
@Suite("Account settings and time zone", .serialized)
struct AccountSettingsTests {

    private func makeViewModel(_ env: AppEnvironment) -> SettingsViewModel {
        SettingsViewModel(
            settingsRepository: env.settingsRepository,
            authRepository: env.authRepository,
            reminderRepository: env.reminderRepository
        )
    }

    private func body(_ request: StubServer.Recorded?) -> String {
        request?.body.map { String(decoding: $0, as: UTF8.self) } ?? ""
    }

    // MARK: - The PATCH body

    // "Only the fields sent change", and null CLEARS the city.
    @Test("Each change is one field; a cleared city is an explicit null")
    func changeBodies() throws {
        func json(_ change: SettingsChangeDTO) throws -> String {
            String(decoding: try JSONEncoder().encode(change), as: UTF8.self)
        }
        #expect(try json(.notificationsEnabled(false)) == #"{"notificationsEnabled":false}"#)
        #expect(try json(.reminderMinutesBefore(15)) == #"{"reminderMinutesBefore":15}"#)
        #expect(try json(.preferredCity("Lahore")) == #"{"preferredCity":"Lahore"}"#)
        #expect(try json(.preferredCity(nil)) == #"{"preferredCity":null}"#)
    }

    @Test("Any server minute count shows as the closest choice")
    func nearestReminder() {
        #expect(ReminderLeadTime.nearest(toMinutes: 60) == .oneHour)
        #expect(ReminderLeadTime.nearest(toMinutes: 7) == .fiveMinutes)
        #expect(ReminderLeadTime.nearest(toMinutes: 100) == .twoHours)
        #expect(ReminderLeadTime.nearest(toMinutes: 1000) == .oneDay)
    }

    // MARK: - Reading

    @Test("Opening the app copies the account settings from the server")
    func refreshFromServerLoadsSettings() async throws {
        let server = RecordedEvently.server { method, path, _ in
            method == "GET" && path == "settings"
                ? .json(Fixture.settings(notificationsEnabled: false, reminderMinutesBefore: 30, preferredCity: "Lahore"))
                : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        try await env.refreshFromServer()

        #expect(server.requests("GET", "settings").count == 1)
        #expect(env.settings.notificationsEnabled == false)
        #expect(env.settings.reminderLead == .thirtyMinutes) // local reminders use it at once
        #expect(env.settings.preferredCity == "Lahore")
    }

    @Test("The city field follows the server's value until the user types")
    func cityFollowsServer() async {
        let server = RecordedEvently.server { method, path, _ in
            method == "GET" && path == "settings" ? .json(Fixture.settings(preferredCity: "Lahore")) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = makeViewModel(env)
        #expect(vm.cityDraft == "")

        await vm.onAppear()
        #expect(vm.cityDraft == "Lahore")
        #expect(!vm.canSaveCity)

        vm.editCity("Karachi")
        await vm.onAppear() // a later refresh must not overwrite typing
        #expect(vm.cityDraft == "Karachi")
        #expect(vm.canSaveCity)
    }

    // MARK: - Writing

    @Test("Turning notifications off sends one field and keeps the server's answer")
    func notificationsPatch() async throws {
        let server = RecordedEvently.server { method, path, _ in
            method == "PATCH" && path == "settings" ? .json(Fixture.settings(notificationsEnabled: false)) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = makeViewModel(env)

        await vm.setNotificationsEnabled(false)

        #expect(body(server.requests("PATCH", "settings").first) == #"{"notificationsEnabled":false}"#)
        #expect(env.settings.notificationsEnabled == false)
        #expect(vm.notificationsEnabled == false)
        #expect(vm.errorMessage == nil)
    }

    @Test("A new reminder time is sent in minutes")
    func reminderPatch() async {
        let server = RecordedEvently.server { method, path, _ in
            method == "PATCH" && path == "settings" ? .json(Fixture.settings(reminderMinutesBefore: 120)) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = makeViewModel(env)

        await vm.setReminderLead(.twoHours)

        #expect(body(server.requests("PATCH", "settings").first) == #"{"reminderMinutesBefore":120}"#)
        #expect(env.settings.reminderLead == .twoHours)
    }

    @Test("An empty city clears it on the server")
    func clearCity() async {
        let server = RecordedEvently.server { method, path, _ in
            guard path == "settings" else { return nil }
            return method == "GET"
                ? .json(Fixture.settings(preferredCity: "Lahore"))
                : .json(Fixture.settings(preferredCity: nil))
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = makeViewModel(env)
        await vm.onAppear()

        vm.editCity("   ")
        await vm.saveCity()

        #expect(body(server.requests("PATCH", "settings").first) == #"{"preferredCity":null}"#)
        #expect(env.settings.preferredCity == "")
        #expect(vm.statusMessage == "Preferred city cleared.")
    }

    @Test("A city over 100 characters is refused before any request")
    func cityTooLong() async {
        let server = RecordedEvently.server()
        let vm = makeViewModel(TestSupport.makeEnvironment(server: server))

        vm.editCity(String(repeating: "a", count: 101))
        #expect(vm.cityError == "Use at most 100 characters.")
        #expect(!vm.canSaveCity)
        await vm.saveCity()
        #expect(server.requests("PATCH", "settings").isEmpty)
    }

    // Server first: offline, nothing changes on the phone either.
    @Test("Offline, a change fails with a message and nothing changes")
    func offlineChange() async {
        let isOnline = Flag(true)
        let env = TestSupport.makeEnvironment(server: RecordedEvently.server(isOnline: isOnline))
        let vm = makeViewModel(env)
        isOnline.value = false

        await vm.setNotificationsEnabled(false)

        #expect(vm.errorMessage != nil)
        #expect(env.settings.notificationsEnabled == true)
        #expect(vm.notificationsEnabled == true) // the toggle flips back
    }

    // PRIVACY: the next user mustn't inherit these; the theme is the phone's.
    @Test("Log out forgets the account settings but keeps the theme")
    func logoutClearsAccountSettings() async {
        let env = TestSupport.makeEnvironment()
        env.settings.setTheme(.dark)
        env.settings.applyAccountSettings(notificationsEnabled: false, reminderLead: .oneDay, preferredCity: "Lahore")

        await env.authRepository.logout()

        #expect(env.settings.notificationsEnabled == true)
        #expect(env.settings.reminderLead == .oneHour)
        #expect(env.settings.preferredCity == "")
        #expect(env.settings.theme == .dark)
    }

    // MARK: - Time zone

    // The recorded user is in Asia/Karachi, like the test "phone".
    @Test("Same time zone: nothing is sent")
    func timeZoneUnchanged() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)
        try await env.profileRepository.refreshProfile()
        #expect(server.requests("PATCH", "auth/me").isEmpty)
    }

    // The server writes reminder texts in the user's zone (Android found
    // them 5 hours off before this).
    @Test("Another time zone on the phone is sent to the server")
    func timeZoneChanged() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server, phoneTimeZone: "Europe/Berlin")
        try await env.profileRepository.refreshProfile()

        let patches = server.requests("PATCH", "auth/me")
        #expect(patches.count == 1)
        // Decoded, not compared as text: JSONEncoder writes "/" as "\/"
        // ("Europe\/Berlin"), which is the same JSON string.
        let sent = try JSONSerialization.jsonObject(with: try #require(patches.first?.body)) as? [String: String]
        #expect(sent == ["timeZone": "Europe/Berlin"]) // ONLY the time zone
    }

    @Test("A failed time-zone update doesn't stop the profile from loading")
    func timeZoneFailureIsQuiet() async throws {
        let server = RecordedEvently.server { method, path, _ in
            method == "PATCH" && path == "auth/me" ? .json(#"{"detail":"Boom","code":"INTERNAL"}"#, status: 500) : nil
        }
        let env = TestSupport.makeEnvironment(server: server, phoneTimeZone: "Europe/Berlin")
        let profile = try await env.profileRepository.refreshProfile()
        #expect(profile.name == "Alex Morgan")
    }
}
