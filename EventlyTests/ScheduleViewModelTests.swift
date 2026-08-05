//
//  ScheduleViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("ScheduleViewModel", .serialized)
struct ScheduleViewModelTests {

    @Test("onAppear refreshes and loads the event's sessions")
    func loadsSessions() async {
        let env = TestSupport.makeEnvironment()
        let vm = ScheduleViewModel(eventId: "evt-1", scheduleRepository: env.scheduleRepository)
        await vm.onAppear()

        #expect(vm.state.sessions.count == 4)
        #expect(!vm.state.isLoading)
        #expect(!vm.state.days().isEmpty) // grouped into ≥1 day (timezone-dependent)
    }

    @Test("Unknown event yields an empty agenda")
    func emptyAgenda() async {
        let env = TestSupport.makeEnvironment()
        let vm = ScheduleViewModel(eventId: "no-such-event", scheduleRepository: env.scheduleRepository)
        await vm.onAppear()

        #expect(vm.state.isEmpty)
    }

    @Test("Bookmark toggle persists on the session")
    func bookmarkPersists() async throws {
        let env = TestSupport.makeEnvironment()
        let vm = ScheduleViewModel(eventId: "evt-1", scheduleRepository: env.scheduleRepository)
        await vm.onAppear()

        let first = try #require(vm.state.sessions.first)
        #expect(!first.isBookmarked)
        vm.toggleBookmark(first)

        let updated = try #require(vm.state.sessions.first { $0.id == first.id })
        #expect(updated.isBookmarked)
        // Reflected in the store.
        let stored = try env.scheduleRepository.sessions(forEvent: "evt-1").first { $0.id == first.id }
        #expect(stored?.isBookmarked == true)
    }

    @Test("Selecting a day filters the visible sessions")
    func dayFilter() async throws {
        let env = TestSupport.makeEnvironment()
        let vm = ScheduleViewModel(eventId: "evt-1", scheduleRepository: env.scheduleRepository)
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
        #expect(partitioned == 4)

        // A day with no sessions filters everything out.
        let otherDay = try #require(days.first).addingTimeInterval(30 * 86_400)
        vm.selectDay(otherDay)
        #expect(vm.state.visibleSessions().isEmpty)

        vm.selectDay(nil)
        #expect(vm.state.visibleSessions().count == 4)
    }
}
