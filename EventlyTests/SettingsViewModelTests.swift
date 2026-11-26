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
    @Test("Updating settings flows through to the shared store")
    func updateSettings() {
        let env = TestSupport.makeEnvironment()
        let vm = makeViewModel(env: env)

        vm.setTheme(.dark)
        vm.setNotificationsEnabled(false)
        vm.setPreferredCity("Austin")

        #expect(vm.settings.theme == .dark)
        #expect(vm.settings.notificationsEnabled == false)
        #expect(vm.settings.preferredCity == "Austin")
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
