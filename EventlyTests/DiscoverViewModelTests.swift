//
//  DiscoverViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("DiscoverViewModel", .serialized)
struct DiscoverViewModelTests {

    private func makeViewModel() -> (DiscoverViewModel, AppEnvironment) {
        let env = TestSupport.makeEnvironment()
        let vm = DiscoverViewModel(
            eventRepository: env.eventRepository,
            savedEventRepository: env.savedEventRepository
        )
        return (vm, env)
    }

    @Test("onAppear refreshes and populates featured and upcoming")
    func onAppearSuccess() async {
        let (vm, _) = makeViewModel()
        await vm.onAppear()

        #expect(!vm.state.isLoading)
        #expect(vm.state.hasLoaded)
        #expect(vm.state.upcoming.count == 10)
        #expect(!vm.state.featured.isEmpty)
        #expect(vm.state.errorMessage == nil)
    }

    @Test("Refresh surfaces an error when the service fails, keeping the UI usable")
    func refreshError() async {
        let env = TestSupport.makeEnvironment(
            eventService: FakeEventService(artificialDelay: .zero, shouldThrowError: true)
        )
        let vm = DiscoverViewModel(
            eventRepository: env.eventRepository,
            savedEventRepository: env.savedEventRepository
        )
        await vm.onAppear()

        #expect(vm.state.errorMessage != nil)
        #expect(vm.state.isEmpty)
        #expect(!vm.state.isRefreshing)
    }

    @Test("Selecting a category filters the upcoming list")
    func categorySelection() async {
        let (vm, _) = makeViewModel()
        await vm.onAppear()

        vm.selectCategory(.design)
        let allDesign = vm.state.upcoming.allSatisfy { $0.category == .design }
        #expect(vm.state.selectedCategory == .design)
        #expect(!vm.state.upcoming.isEmpty)
        #expect(allDesign)

        vm.selectCategory(nil)
        #expect(vm.state.upcoming.count == 10)
    }

    @Test("Toggling save updates the event's saved flag")
    func toggleSave() async throws {
        let (vm, _) = makeViewModel()
        await vm.onAppear()

        let target = try #require(vm.state.upcoming.first { !$0.isSaved })
        vm.toggleSave(target)

        let updated = try #require(vm.state.upcoming.first { $0.id == target.id })
        #expect(updated.isSaved)

        vm.toggleSave(updated)
        let reverted = try #require(vm.state.upcoming.first { $0.id == target.id })
        #expect(!reverted.isSaved)
    }
}
