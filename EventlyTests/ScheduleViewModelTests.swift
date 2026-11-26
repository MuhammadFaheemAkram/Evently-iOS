//
//  ScheduleViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

/// The agenda against the recorded API (Phase 9A): Design Systems Summit
/// has 3 sessions on 27 Nov 2026.
@MainActor
@Suite("ScheduleViewModel", .serialized)
struct ScheduleViewModelTests {

    private func makeViewModel(eventId: String = Fixture.designSummitId, server: StubServer = RecordedEvently.server()) -> (ScheduleViewModel, AppEnvironment) {
        let env = TestSupport.makeEnvironment(server: server)
        return (ScheduleViewModel(eventId: eventId, scheduleRepository: env.scheduleRepository), env)
    }

    @Test("onAppear refreshes and loads the event's sessions")
    func loadsSessions() async {
        let (vm, _) = makeViewModel()
        await vm.onAppear()

        #expect(vm.state.sessions.count == 3)
        #expect(vm.state.sessions.first?.speakerName == "Design Loop")
        #expect(!vm.state.isLoading)
        #expect(!vm.state.days().isEmpty) // grouped into ≥1 day (timezone-dependent)
    }

    // An unknown event (404) has no agenda: empty, with the reason.
    @Test("Unknown event yields an empty agenda")
    func emptyAgenda() async {
        let server = RecordedEvently.server { _, path, _ in
            path.hasSuffix("/sessions") ? .json(Fixture.text("error_404_event"), status: 404) : nil
        }
        let (vm, _) = makeViewModel(eventId: "00000000-0000-0000-0000-000000000000", server: server)
        await vm.onAppear()

        #expect(vm.state.isEmpty)
        #expect(vm.state.errorMessage == "Event 00000000-0000-0000-0000-000000000000 was not found.")
        #expect(!vm.state.isLoading)
    }

    // The bookmark is saved on the server, then in the cache.
    @Test("Bookmark toggle persists on the session")
    func bookmarkPersists() async throws {
        let (vm, env) = makeViewModel()
        await vm.onAppear()

        let first = try #require(vm.state.sessions.first)
        #expect(!first.isBookmarked)
        await vm.toggleBookmark(first)

        let updated = try #require(vm.state.sessions.first { $0.id == first.id })
        #expect(updated.isBookmarked)
        // Reflected in the store.
        let stored = try env.scheduleRepository.sessions(forEvent: Fixture.designSummitId).first { $0.id == first.id }
        #expect(stored?.isBookmarked == true)
    }

    // Offline, the bookmark can't be saved: the star must stay off.
    @Test("Bookmark toggle offline shows an error and changes nothing")
    func bookmarkOffline() async throws {
        let isOnline = Flag(true)
        let (vm, _) = makeViewModel(server: RecordedEvently.server(isOnline: isOnline))
        await vm.onAppear()
        let first = try #require(vm.state.sessions.first)

        isOnline.value = false
        await vm.toggleBookmark(first)

        #expect(vm.state.sessions.first { $0.id == first.id }?.isBookmarked == false)
        #expect(vm.state.errorMessage == AppError.network.errorDescription)
    }

    @Test("Selecting a day filters the visible sessions")
    func dayFilter() async throws {
        let (vm, _) = makeViewModel()
        await vm.onAppear()

        // Selecting each present day partitions the sessions (sum == total),
        // independent of how many days the timezone splits them into.
        let days = vm.state.days()
        #expect(!days.isEmpty)
        var partitioned = 0
        for day in days {
            vm.selectDay(day)
            let count = vm.state.visibleSessions().count
            #expect(count > 0)
            partitioned += count
        }
        #expect(partitioned == 3)

        // A day with no sessions filters everything out.
        let otherDay = try #require(days.first).addingTimeInterval(30 * 86_400)
        vm.selectDay(otherDay)
        #expect(vm.state.visibleSessions().isEmpty)

        vm.selectDay(nil)
        #expect(vm.state.visibleSessions().count == 3)
    }
}
