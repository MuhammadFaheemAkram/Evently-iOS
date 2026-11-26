//
//  SearchViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

/// Search against the recorded API (Phase 9A): any query answers with the
/// recorded "workshop" results (Design Systems Summit, Learning Habits Workshop).
@MainActor
@Suite("SearchViewModel", .serialized)
struct SearchViewModelTests {

    private func makeViewModel(server: StubServer = RecordedEvently.server()) -> (SearchViewModel, AppEnvironment) {
        let environment = TestSupport.makeEnvironment(server: server)
        let vm = SearchViewModel(
            searchRepository: environment.searchRepository,
            savedEventRepository: environment.savedEventRepository,
            clock: environment.clock,
            debounceInterval: .zero
        )
        return (vm, environment)
    }

    @Test("Searching returns the server's matches")
    func searchSuccess() async {
        let (vm, _) = makeViewModel()
        vm.queryChanged("workshop")
        await vm.performSearch()

        #expect(vm.state.hasSearched)
        #expect(vm.state.results.map(\.title) == ["Design Systems Summit", "Learning Habits Workshop"])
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
        vm.queryChanged("workshop")
        await vm.submit()

        #expect(vm.state.recentSearches.contains("workshop"))
        #expect(vm.state.results.contains { $0.id == Fixture.designSummitId })
    }

    // Filters run on the phone, over the server's results.
    @Test("Category filter narrows the results")
    func filterNarrows() async {
        let (vm, _) = makeViewModel()
        vm.queryChanged("workshop")
        await vm.performSearch()
        #expect(vm.state.results.count == 2)

        vm.applyFilters(EventFilters(category: .education))
        await vm.performSearch()

        let allEducation = vm.state.results.allSatisfy { $0.category == .education }
        #expect(allEducation)
        #expect(vm.state.results.map(\.id) == [Fixture.learningHabitsId])
    }

    @Test("Toggling save flips the result's saved flag and persists")
    func toggleSave() async throws {
        let (vm, env) = makeViewModel()
        vm.queryChanged("workshop")
        await vm.performSearch()

        let target = try #require(vm.state.results.first)
        #expect(!target.isSaved)
        await vm.toggleSave(target)

        let updated = try #require(vm.state.results.first { $0.id == target.id })
        #expect(updated.isSaved)
        let inStore = (try? env.savedEventRepository.isSaved(eventId: target.id)) ?? false
        #expect(inStore)
    }

    @Test("Clearing recents empties the list")
    func clearRecents() async {
        let (vm, _) = makeViewModel()
        vm.queryChanged("workshop")
        await vm.submit()
        #expect(!vm.state.recentSearches.isEmpty)

        vm.clearRecents()
        #expect(vm.state.recentSearches.isEmpty)
    }

    // A server ERROR (not "offline", which falls back to the cache) is shown.
    @Test("Search failure surfaces an error message")
    func searchError() async {
        let server = StubServer { _, _, _ in
            .json(#"{"detail":"Something went wrong on our side.","code":"INTERNAL_ERROR"}"#, status: 500)
        }
        let (vm, _) = makeViewModel(server: server)
        vm.queryChanged("workshop")
        await vm.performSearch()

        #expect(vm.state.errorMessage == "Something went wrong on our side.")
        #expect(vm.state.results.isEmpty)
    }
}
