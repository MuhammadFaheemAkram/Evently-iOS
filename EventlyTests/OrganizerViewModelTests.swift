//
//  OrganizerViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("OrganizerViewModel", .serialized)
struct OrganizerViewModelTests {

    private func makeViewModel(organizerId: String, env: AppEnvironment) -> OrganizerViewModel {
        OrganizerViewModel(
            organizerId: organizerId,
            organizerRepository: env.organizerRepository,
            savedEventRepository: env.savedEventRepository
        )
    }

    @Test("Loads the organizer and their events")
    func loads() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()

        let vm = makeViewModel(organizerId: "org-1", env: env)
        await vm.onAppear()

        #expect(vm.state.organizer?.name == "TechForward")
        #expect(vm.state.events.count == 4)
        let allOrg1 = vm.state.events.allSatisfy { $0.organizer.id == "org-1" }
        #expect(allOrg1)
    }

    @Test("Unknown organizer surfaces an error")
    func unknown() async {
        let env = TestSupport.makeEnvironment()
        let vm = makeViewModel(organizerId: "no-such-org", env: env)
        await vm.onAppear()

        #expect(vm.state.organizer == nil)
        #expect(vm.state.errorMessage != nil)
    }

    @Test("Saving from the organizer screen updates the event")
    func toggleSave() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()

        let vm = makeViewModel(organizerId: "org-1", env: env)
        await vm.onAppear()

        let target = try #require(vm.state.events.first)
        vm.toggleSave(target)

        let updated = try #require(vm.state.events.first { $0.id == target.id })
        #expect(updated.isSaved)
    }
}
