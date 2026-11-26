//
//  SavedViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

/// The Saved tab reads cached events flagged `isSaved`; saving and
/// unsaving go to the server first (Phase 9A).
@MainActor
@Suite("SavedViewModel", .serialized)
struct SavedViewModelTests {

    // A fresh account has nothing saved (recorded saved list is empty).
    @Test("Starts empty when nothing is saved")
    func startsEmpty() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()

        let vm = SavedViewModel(savedEventRepository: env.savedEventRepository)
        vm.onAppear()
        #expect(vm.state.isEmpty)
    }

    @Test("Shows events that have been saved")
    func showsSaved() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()
        try await env.savedEventRepository.setSaved(true, eventId: Fixture.designSummitId)

        let vm = SavedViewModel(savedEventRepository: env.savedEventRepository)
        vm.onAppear()

        #expect(vm.state.events.map(\.id) == [Fixture.designSummitId])
    }

    // Swipe to remove: DELETE on the server, then gone from the list.
    @Test("Removing a saved event takes it off the list")
    func remove() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()
        try await env.savedEventRepository.setSaved(true, eventId: Fixture.designSummitId)
        try await env.savedEventRepository.setSaved(true, eventId: Fixture.composeClinicId)

        let vm = SavedViewModel(savedEventRepository: env.savedEventRepository)
        vm.onAppear()
        #expect(vm.state.events.count == 2)

        let toRemove = try #require(vm.state.events.first { $0.id == Fixture.designSummitId })
        await vm.remove(toRemove)

        #expect(vm.state.events.map(\.id) == [Fixture.composeClinicId])
        #expect((try? env.savedEventRepository.isSaved(eventId: Fixture.designSummitId)) == false)
        #expect(server.requests("DELETE", "me/saved-events/\(Fixture.designSummitId)").count == 1)
    }

    // Offline, a remove fails: the row must stay (it's still saved on the server).
    @Test("Removing offline keeps the event and shows an error")
    func removeOffline() async throws {
        let isOnline = Flag(true)
        let env = TestSupport.makeEnvironment(server: RecordedEvently.server(isOnline: isOnline))
        try await env.eventRepository.refreshEvents()
        try await env.savedEventRepository.setSaved(true, eventId: Fixture.designSummitId)
        let vm = SavedViewModel(savedEventRepository: env.savedEventRepository)
        vm.onAppear()

        isOnline.value = false
        await vm.remove(try #require(vm.state.events.first))

        #expect(vm.state.events.map(\.id) == [Fixture.designSummitId])
        #expect(vm.state.errorMessage == AppError.network.errorDescription)
    }

    // Two screens, one source of truth: the shared SwiftData cache.
    @Test("Flow: saving in search shows up in saved")
    func searchToSavedFlow() async throws {
        let env = TestSupport.makeEnvironment()

        // Save via the Search view model.
        let search = SearchViewModel(
            searchRepository: env.searchRepository,
            savedEventRepository: env.savedEventRepository,
            clock: env.clock,
            debounceInterval: .zero
        )
        search.queryChanged("workshop")
        await search.performSearch()
        let target = try #require(search.state.results.first)
        await search.toggleSave(target)

        // It appears in the Saved view model, backed by the same store.
        let saved = SavedViewModel(savedEventRepository: env.savedEventRepository)
        saved.onAppear()
        #expect(saved.state.events.contains { $0.id == target.id })
    }
}
