//
//  SavedViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("SavedViewModel", .serialized)
struct SavedViewModelTests {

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
        try env.savedEventRepository.setSaved(true, eventId: "evt-1")

        let vm = SavedViewModel(savedEventRepository: env.savedEventRepository)
        vm.onAppear()

        #expect(vm.state.events.map(\.id) == ["evt-1"])
    }

    @Test("Removing a saved event takes it off the list")
    func remove() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()
        try env.savedEventRepository.setSaved(true, eventId: "evt-1")
        try env.savedEventRepository.setSaved(true, eventId: "evt-3")

        let vm = SavedViewModel(savedEventRepository: env.savedEventRepository)
        vm.onAppear()
        #expect(vm.state.events.count == 2)

        let toRemove = try #require(vm.state.events.first { $0.id == "evt-1" })
        vm.remove(toRemove)

        #expect(vm.state.events.map(\.id) == ["evt-3"])
        #expect((try? env.savedEventRepository.isSaved(eventId: "evt-1")) == false)
    }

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
        search.queryChanged("iOS")
        await search.performSearch()
        let target = try #require(search.state.results.first)
        search.toggleSave(target)

        // It appears in the Saved view model, backed by the same store.
        let saved = SavedViewModel(savedEventRepository: env.savedEventRepository)
        saved.onAppear()
        #expect(saved.state.events.contains { $0.id == target.id })
    }
}
