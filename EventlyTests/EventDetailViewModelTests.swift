//
//  EventDetailViewModelTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("EventDetailViewModel", .serialized)
struct EventDetailViewModelTests {

    private func makeViewModel(eventId: String, env: AppEnvironment? = nil) -> EventDetailViewModel {
        let environment = env ?? TestSupport.makeEnvironment()
        return EventDetailViewModel(
            eventId: eventId,
            eventRepository: environment.eventRepository,
            savedEventRepository: environment.savedEventRepository,
            organizerRepository: environment.organizerRepository,
            scheduleRepository: environment.scheduleRepository,
            reminderRepository: environment.reminderRepository
        )
    }

    @Test("onAppear loads the event, organizer, and agenda preview")
    func onAppearSuccess() async {
        let vm = makeViewModel(eventId: "evt-1")
        await vm.onAppear()

        #expect(!vm.state.isLoading)
        #expect(vm.state.event?.title == "iOS Dev Summit 2026")
        #expect(vm.state.organizer?.name == "TechForward")
        #expect(!vm.state.schedulePreview.isEmpty)
        #expect(vm.state.schedulePreview.count <= 3)
        #expect(vm.state.errorMessage == nil)
    }

    @Test("Unknown event surfaces an error")
    func unknownEvent() async {
        let vm = makeViewModel(eventId: "does-not-exist")
        await vm.onAppear()

        #expect(vm.state.event == nil)
        #expect(vm.state.errorMessage != nil)
    }

    @Test("Toggling save persists on the event")
    func toggleSave() async {
        let env = TestSupport.makeEnvironment()
        let vm = makeViewModel(eventId: "evt-1", env: env)
        await vm.onAppear()

        #expect(vm.state.event?.isSaved == false)
        vm.toggleSave()
        #expect(vm.state.event?.isSaved == true)
        // The change is reflected in the store, not just local state.
        let savedInStore = (try? env.savedEventRepository.isSaved(eventId: "evt-1")) ?? false
        #expect(savedInStore)
    }

    @Test("Reminder toggle schedules and cancels a local reminder")
    func reminderToggle() async {
        let env = TestSupport.makeEnvironment()
        let vm = makeViewModel(eventId: "evt-1", env: env)
        await vm.onAppear()
        let scheduler = TestSupport.scheduler(of: env)

        #expect(vm.state.isReminderOn == false)

        await vm.setReminder(true)
        #expect(vm.state.isReminderOn)
        #expect(scheduler.scheduledReminders.contains { $0.eventId == "evt-1" })

        await vm.setReminder(false)
        #expect(vm.state.isReminderOn == false)
        #expect(scheduler.scheduledReminders.isEmpty)
    }
}
