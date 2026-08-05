//
//  SearchViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("SearchViewModel", .serialized)
struct SearchViewModelTests {

    private func makeViewModel(env: AppEnvironment? = nil) -> (SearchViewModel, AppEnvironment) {
        let environment = env ?? TestSupport.makeEnvironment()
        let vm = SearchViewModel(
            searchRepository: environment.searchRepository,
            savedEventRepository: environment.savedEventRepository,
            clock: environment.clock,
            debounceInterval: .zero
        )
        return (vm, environment)
    }

    @Test("Searching by title returns matching events")
    func searchSuccess() async {
        let (vm, _) = makeViewModel()
        vm.queryChanged("iOS")
        await vm.performSearch()

        #expect(vm.state.hasSearched)
        #expect(vm.state.results.contains { $0.id == "evt-1" })
        #expect(!vm.state.isSearching)
    }

    @Test("Empty query shows recents and no results")
    func emptyQuery() async {
        let (vm, _) = makeViewModel()
        vm.queryChanged("")
        #expect(vm.state.results.isEmpty)
        #expect(!vm.state.hasSearched)
        #expect(vm.state.showsRecents)
    }

    @Test("Submitting records a recent search")
    func submitRecordsRecent() async {
        let (vm, _) = makeViewModel()
        vm.queryChanged("iOS")
        await vm.submit()

        #expect(vm.state.recentSearches.contains("iOS"))
        #expect(vm.state.results.contains { $0.id == "evt-1" })
    }

    @Test("Category filter narrows the results")
    func filterNarrows() async {
        let (vm, _) = makeViewModel()
        vm.queryChanged("TechForward")
        await vm.performSearch()
        let unfilteredCount = vm.state.results.count
        #expect(unfilteredCount == 4)

        vm.applyFilters(EventFilters(category: .technology))
        await vm.performSearch()

        let allTech = vm.state.results.allSatisfy { $0.category == .technology }
        #expect(allTech)
        #expect(vm.state.results.count == 2)
    }

    @Test("Toggling save flips the result's saved flag and persists")
    func toggleSave() async throws {
        let (vm, env) = makeViewModel()
        vm.queryChanged("iOS")
        await vm.performSearch()

        let target = try #require(vm.state.results.first)
        #expect(!target.isSaved)
        vm.toggleSave(target)

        let updated = try #require(vm.state.results.first { $0.id == target.id })
        #expect(updated.isSaved)
        let inStore = (try? env.savedEventRepository.isSaved(eventId: target.id)) ?? false
        #expect(inStore)
    }

    @Test("Clearing recents empties the list")
    func clearRecents() async {
        let (vm, _) = makeViewModel()
        vm.queryChanged("iOS")
        await vm.submit()
        #expect(!vm.state.recentSearches.isEmpty)

        vm.clearRecents()
        #expect(vm.state.recentSearches.isEmpty)
    }

    @Test("Search failure surfaces an error message")
    func searchError() async {
        let env = TestSupport.makeEnvironment(
            eventService: FakeEventService(artificialDelay: .zero, shouldThrowError: true)
        )
        let (vm, _) = makeViewModel(env: env)
        vm.queryChanged("iOS")
        await vm.performSearch()

        #expect(vm.state.errorMessage != nil)
        #expect(vm.state.results.isEmpty)
    }
}
