//
//  ProfileViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

/// The profile is whoever logged in (Phase 9A): `GET /auth/me` (recorded:
/// Alex Morgan, attendee@evently.app), renamed with `PATCH /auth/me`.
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

    // The screen shows the logged-in user from the server, with empty counts.
    @Test("onAppear loads the logged-in user's profile and zero counts")
    func loadsProfile() async throws {
        let env = TestSupport.makeEnvironment()

        let vm = makeViewModel(env: env)
        await vm.onAppear()

        #expect(vm.state.profile?.name == "Alex Morgan")
        #expect(vm.state.profile?.email == "attendee@evently.app")
        #expect(vm.state.rsvpCount == 0)
        #expect(vm.state.savedCount == 0)
        #expect(vm.state.errorMessage == nil)
    }

    // Offline before the first download: there's no profile to show, so say why.
    @Test("Offline with nothing cached shows an error")
    func offlineWithoutCache() async {
        let vm = makeViewModel(env: TestSupport.makeEnvironment(server: TestSupport.offlineServer()))
        await vm.onAppear()

        #expect(vm.state.profile == nil)
        #expect(vm.state.errorMessage == AppError.network.errorDescription)
    }

    // The counters on the profile come from the cached tickets and saved events.
    @Test("RSVP and saved counts reflect the store")
    func counts() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()
        _ = try await env.rsvpRepository.rsvp(
            eventId: Fixture.designSummitId, ticketOptionId: Fixture.standardOptionId, note: nil, idempotencyKey: "key-profile-1"
        )
        try await env.savedEventRepository.setSaved(true, eventId: Fixture.composeClinicId)
        try await env.savedEventRepository.setSaved(true, eventId: Fixture.founderBreakfastId)

        let vm = makeViewModel(env: env)
        await vm.onAppear()

        #expect(vm.state.rsvpCount == 1)
        #expect(vm.state.savedCount == 2)
    }

    // Renaming goes to the server; the EMAIL is the login and can't change.
    @Test("Editing the name is sent to the server and the server's copy is shown")
    func edit() async throws {
        let server = RecordedEvently.server { method, path, _ in
            method == "PATCH" && path == "auth/me" ? .json(Fixture.me(fullName: "Sam Rivera")) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = makeViewModel(env: env)
        await vm.onAppear()

        await vm.save(name: "  Sam Rivera ")

        let sent = try #require(server.requests("PATCH", "auth/me").first).bodyJSON
        #expect(sent["fullName"] as? String == "Sam Rivera")   // trimmed
        #expect(sent["email"] == nil)                           // read-only
        #expect(vm.state.profile?.name == "Sam Rivera")
        #expect(try env.profileRepository.profile()?.email == "attendee@evently.app")
    }
}
