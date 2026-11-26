//
//  OrganizerViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

/// The organizer screen against the recorded API (Phase 9A): Design Loop,
/// which hosts one upcoming event (Design Systems Summit).
@MainActor
@Suite("OrganizerViewModel", .serialized)
struct OrganizerViewModelTests {

    private func makeViewModel(organizerId: String = Fixture.designLoopId, env: AppEnvironment) -> OrganizerViewModel {
        OrganizerViewModel(
            organizerId: organizerId,
            organizerRepository: env.organizerRepository,
            savedEventRepository: env.savedEventRepository
        )
    }

    // GET /organizers/{id} and its events, both shown.
    @Test("Loads the organizer and their events")
    func loads() async throws {
        let env = TestSupport.makeEnvironment()

        let vm = makeViewModel(env: env)
        await vm.onAppear()

        #expect(vm.state.organizer?.name == "Design Loop")
        #expect(vm.state.organizer?.totalEvents == 1)
        #expect(vm.state.events.map(\.title) == ["Design Systems Summit"])
        let allDesignLoop = vm.state.events.allSatisfy { $0.organizer.id == Fixture.designLoopId }
        #expect(allDesignLoop)
        #expect(!vm.state.isLoading)
    }

    // A 404 must end in a message, not an empty screen.
    @Test("Unknown organizer surfaces an error")
    func unknown() async {
        let server = RecordedEvently.server { _, path, _ in
            path.hasPrefix("organizers/") ? .json(#"{"detail":"Organizer not found.","code":"NOT_FOUND"}"#, status: 404) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = makeViewModel(organizerId: "00000000-0000-0000-0000-000000000000", env: env)
        await vm.onAppear()

        #expect(vm.state.organizer == nil)
        #expect(vm.state.errorMessage == "Organizer not found.")
    }

    // Saving from here goes to the server and shows in the list at once.
    @Test("Saving from the organizer screen updates the event")
    func toggleSave() async throws {
        let env = TestSupport.makeEnvironment()

        let vm = makeViewModel(env: env)
        await vm.onAppear()

        let target = try #require(vm.state.events.first)
        await vm.toggleSave(target)

        let updated = try #require(vm.state.events.first { $0.id == target.id })
        #expect(updated.isSaved)
    }
}
