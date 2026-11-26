//
//  DiscoverViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

/// Discover against the recorded API (Phase 9A): 7 upcoming events, 2 featured.
@MainActor
@Suite("DiscoverViewModel", .serialized)
struct DiscoverViewModelTests {

    private func makeViewModel(server: StubServer = RecordedEvently.server()) -> (DiscoverViewModel, AppEnvironment) {
        let env = TestSupport.makeEnvironment(server: server)
        let vm = DiscoverViewModel(
            eventRepository: env.eventRepository,
            savedEventRepository: env.savedEventRepository
        )
        return (vm, env)
    }

    // The first screen the user sees: it must fill both sections.
    @Test("onAppear refreshes and populates featured and upcoming")
    func onAppearSuccess() async {
        let (vm, _) = makeViewModel()
        await vm.onAppear()

        #expect(!vm.state.isLoading)
        #expect(vm.state.hasLoaded)
        #expect(vm.state.upcoming.count == 7)
        #expect(vm.state.featured.map(\.title) == ["Design Systems Summit", "Compose Performance Clinic"])
        #expect(vm.state.errorMessage == nil)
    }

    // No connection on first launch: an error to retry from, not a spinner forever.
    @Test("Refresh surfaces an error when the server can't be reached, keeping the UI usable")
    func refreshError() async {
        let (vm, _) = makeViewModel(server: TestSupport.offlineServer())
        await vm.onAppear()

        #expect(vm.state.errorMessage == AppError.network.errorDescription)
        #expect(vm.state.isEmpty)
        #expect(!vm.state.isRefreshing)
        #expect(!vm.state.isLoading)
    }

    // Category chips filter the cached list without another request.
    @Test("Selecting a category filters the upcoming list")
    func categorySelection() async {
        let (vm, _) = makeViewModel()
        await vm.onAppear()

        vm.selectCategory(.design)
        #expect(vm.state.selectedCategory == .design)
        #expect(vm.state.upcoming.map(\.title) == ["Design Systems Summit"])

        vm.selectCategory(.music)
        #expect(vm.state.upcoming.map(\.title) == ["Live Music in the Park"])

        vm.selectCategory(nil)
        #expect(vm.state.upcoming.count == 7)
    }

    // Saving is server-first now: the heart fills only after the 204.
    @Test("Toggling save updates the event's saved flag")
    func toggleSave() async throws {
        let (vm, _) = makeViewModel()
        await vm.onAppear()

        let target = try #require(vm.state.upcoming.first { !$0.isSaved })
        await vm.toggleSave(target)

        let updated = try #require(vm.state.upcoming.first { $0.id == target.id })
        #expect(updated.isSaved)

        await vm.toggleSave(updated)
        let reverted = try #require(vm.state.upcoming.first { $0.id == target.id })
        #expect(!reverted.isSaved)
    }

    // Offline, the save fails: the heart must NOT pretend it worked.
    @Test("A save that fails offline shows an error and leaves the flag alone")
    func toggleSaveOffline() async throws {
        let isOnline = Flag(true)
        let (vm, _) = makeViewModel(server: RecordedEvently.server(isOnline: isOnline))
        await vm.onAppear()
        let target = try #require(vm.state.upcoming.first)

        isOnline.value = false
        await vm.toggleSave(target)

        #expect(vm.state.errorMessage == AppError.network.errorDescription)
        #expect(vm.state.upcoming.first { $0.id == target.id }?.isSaved == false)
    }
}
