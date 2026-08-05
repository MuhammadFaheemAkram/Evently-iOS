//
//  ProfileViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("ProfileViewModel", .serialized)
struct ProfileViewModelTests {

    private func makeViewModel(env: AppEnvironment) -> ProfileViewModel {
        ProfileViewModel(
            profileRepository: env.profileRepository,
            ticketRepository: env.ticketRepository,
            savedEventRepository: env.savedEventRepository
        )
    }

    @Test("onAppear loads the default profile and zero counts")
    func loadsDefault() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()

        let vm = makeViewModel(env: env)
        vm.onAppear()

        #expect(vm.state.profile?.name == "Alex Morgan")
        #expect(vm.state.rsvpCount == 0)
        #expect(vm.state.savedCount == 0)
    }

    @Test("RSVP and saved counts reflect the store")
    func counts() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()
        _ = try await env.rsvpRepository.rsvp(eventId: "evt-1", userName: "A", ticketType: .standard, note: nil)
        try env.savedEventRepository.setSaved(true, eventId: "evt-3")
        try env.savedEventRepository.setSaved(true, eventId: "evt-5")

        let vm = makeViewModel(env: env)
        vm.onAppear()

        #expect(vm.state.rsvpCount == 1)
        #expect(vm.state.savedCount == 2)
    }

    @Test("Editing the profile persists")
    func edit() async throws {
        let env = TestSupport.makeEnvironment()
        let vm = makeViewModel(env: env)
        vm.onAppear()

        vm.save(name: "Sam Rivera", email: "sam@example.com")

        #expect(vm.state.profile?.name == "Sam Rivera")
        #expect(try env.profileRepository.profile().email == "sam@example.com")
    }
}
