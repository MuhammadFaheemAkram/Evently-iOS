//
//  SettingsViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("SettingsViewModel", .serialized)
struct SettingsViewModelTests {

    private func makeViewModel(env: AppEnvironment) -> SettingsViewModel {
        SettingsViewModel(
            settingsRepository: env.settingsRepository,
            authRepository: env.authRepository,
            reminderRepository: env.reminderRepository
        )
    }

    // Settings live in one shared store, so the whole app sees a change.
    // Phase 9B: the theme is the phone's (no request); notifications and
    // city are the account's, saved from the server's answer.
    @Test("Updating settings flows through to the shared store")
    func updateSettings() async {
        let patches = Counter()
        let server = RecordedEvently.server { method, path, _ in
            guard method == "PATCH", path == "settings" else { return nil }
            return patches.next() == 1
                ? .json(Fixture.settings(notificationsEnabled: false))
                : .json(Fixture.settings(notificationsEnabled: false, preferredCity: "Austin"))
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = makeViewModel(env: env)

        vm.setTheme(.dark)
        await vm.setNotificationsEnabled(false)
        vm.editCity("Austin")
        await vm.saveCity()

        #expect(vm.settings.theme == .dark)
        #expect(vm.settings.notificationsEnabled == false)
        #expect(vm.settings.preferredCity == "Austin")
        #expect(vm.statusMessage == "Preferred city updated.")
        #expect(server.requests("PATCH", "settings").count == 2) // the theme sent nothing
        // Same store the rest of the app observes.
        #expect(env.settings.theme == .dark)
    }

    // Phase 9A: "Log out" replaces "Reset demo data". PRIVACY: nothing of
    // this user may stay on the phone for the next one.
    @Test("Log out revokes the session and wipes this user's data")
    func logOut() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()
        try await env.refreshFromServer() // profile, saved, tickets
        try await env.savedEventRepository.setSaved(true, eventId: Fixture.designSummitId)
        #expect(try env.ticketRepository.tickets().count == 1)

        let vm = makeViewModel(env: env)
        await vm.logOut()

        #expect(!vm.isLoggingOut)
        #expect(env.authSession.isLoggedIn == false)              // → login screen
        #expect(server.requests("POST", "auth/logout").count == 1)
        #expect(try env.ticketRepository.tickets().isEmpty)       // wiped
        #expect(try env.savedEventRepository.savedEvents().isEmpty) // wiped
        #expect(try env.eventRepository.upcomingEvents().isEmpty)  // wiped
        #expect(try env.profileRepository.profile() == nil)        // wiped
    }
}
