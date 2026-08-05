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
            demoDataRepository: env.demoDataRepository,
            reminderRepository: env.reminderRepository
        )
    }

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

    @Test("Clear cache removes recent searches and agendas but keeps events")
    func clearCache() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()
        try env.searchRepository.addRecentSearch("swift")
        try await env.scheduleRepository.refreshSchedule(eventId: "evt-1")

        let vm = makeViewModel(env: env)
        vm.clearCache()

        #expect(try env.searchRepository.recentSearches().isEmpty)
        #expect(try env.scheduleRepository.sessions(forEvent: "evt-1").isEmpty)
        #expect(try env.eventRepository.upcomingEvents().count == 10) // events kept
        #expect(vm.statusMessage == "Cache cleared.")
    }

    @Test("Reset demo data wipes everything and re-seeds")
    func resetDemoData() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()
        _ = try await env.rsvpRepository.rsvp(eventId: "evt-1", userName: "A", ticketType: .vip, note: nil)
        try env.savedEventRepository.setSaved(true, eventId: "evt-3")

        let vm = makeViewModel(env: env)
        vm.resetDemoData()

        #expect(try env.ticketRepository.tickets().isEmpty)       // wiped
        #expect(try env.savedEventRepository.savedEvents().isEmpty) // wiped
        #expect(try env.eventRepository.upcomingEvents().count == 10) // re-seeded
        #expect(vm.statusMessage == "Demo data reset.")
    }
}
