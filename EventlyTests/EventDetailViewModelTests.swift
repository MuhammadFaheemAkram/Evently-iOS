//
//  EventDetailViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

/// Event detail against the recorded API (Phase 9A): Design Systems Summit.
@MainActor
@Suite("EventDetailViewModel", .serialized)
struct EventDetailViewModelTests {

    private func makeViewModel(eventId: String = Fixture.designSummitId, env: AppEnvironment? = nil) -> EventDetailViewModel {
        let environment = env ?? TestSupport.makeEnvironment()
        return EventDetailViewModel(
            eventId: eventId,
            eventRepository: environment.eventRepository,
            savedEventRepository: environment.savedEventRepository,
            organizerRepository: environment.organizerRepository,
            scheduleRepository: environment.scheduleRepository,
            reminderRepository: environment.reminderRepository,
            liveSeatsRepository: environment.liveSeatsRepository
        )
    }

    // The detail screen needs the event, who runs it and a taste of the agenda.
    @Test("onAppear loads the event, organizer, and agenda preview")
    func onAppearSuccess() async {
        let vm = makeViewModel()
        await vm.onAppear()

        #expect(!vm.state.isLoading)
        #expect(vm.state.event?.title == "Design Systems Summit")
        #expect(vm.state.event?.address == "24 Mission Avenue")
        #expect(vm.state.organizer?.name == "Design Loop")
        // The detail carries the FULL organizer: no extra request needed.
        #expect(vm.state.organizer?.bio == "Workshops and talks for product designers and design systems teams.")
        #expect(vm.state.schedulePreview.count == 3)
        #expect(vm.state.errorMessage == nil)
    }

    // A 404 (unknown, cancelled or unpublished event) must say so, not spin.
    @Test("Unknown event surfaces an error")
    func unknownEvent() async {
        let server = RecordedEvently.server { method, path, _ in
            method == "GET" && path.hasPrefix("events/") ? .json(Fixture.text("error_404_event"), status: 404) : nil
        }
        let vm = makeViewModel(eventId: "00000000-0000-0000-0000-000000000000", env: TestSupport.makeEnvironment(server: server))
        await vm.onAppear()

        #expect(vm.state.event == nil)
        #expect(vm.state.errorMessage == AppError.notFound.errorDescription)
    }

    // The heart button must change the cached event, not just the screen.
    @Test("Toggling save persists on the event")
    func toggleSave() async {
        let env = TestSupport.makeEnvironment()
        let vm = makeViewModel(env: env)
        await vm.onAppear()

        #expect(vm.state.event?.isSaved == false)
        await vm.toggleSave()
        #expect(vm.state.event?.isSaved == true)
        // The change is reflected in the store, not just local state.
        let savedInStore = (try? env.savedEventRepository.isSaved(eventId: Fixture.designSummitId)) ?? false
        #expect(savedInStore)
    }

    // Reminders are local notifications: on, then off again, leaves nothing behind.
    @Test("Reminder toggle schedules and cancels a local reminder")
    func reminderToggle() async {
        let env = TestSupport.makeEnvironment()
        let vm = makeViewModel(env: env)
        await vm.onAppear()
        let scheduler = TestSupport.scheduler(of: env)

        #expect(vm.state.isReminderOn == false)

        await vm.setReminder(true)
        #expect(vm.state.isReminderOn)
        #expect(scheduler.scheduledReminders.contains { $0.eventId == Fixture.designSummitId })

        await vm.setReminder(false)
        #expect(vm.state.isReminderOn == false)
        #expect(scheduler.scheduledReminders.isEmpty)
    }
}
