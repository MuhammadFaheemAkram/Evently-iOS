//
//  ReminderUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

@MainActor
struct RequestNotificationAuthorizationUseCase {
    let repository: any ReminderRepository
    @discardableResult
    func callAsFunction() async -> Bool { await repository.requestAuthorization() }
}

@MainActor
struct ScheduleEventReminderUseCase {
    let repository: any ReminderRepository
    func callAsFunction(for event: Event) async { await repository.scheduleReminder(for: event) }
}

@MainActor
struct CancelEventReminderUseCase {
    let repository: any ReminderRepository
    func callAsFunction(eventId: String) async { await repository.cancelReminder(eventId: eventId) }
}

@MainActor
struct IsReminderScheduledUseCase {
    let repository: any ReminderRepository
    func callAsFunction(eventId: String) async -> Bool { await repository.isReminderScheduled(eventId: eventId) }
}

@MainActor
struct SendRsvpConfirmationUseCase {
    let repository: any ReminderRepository
    func callAsFunction(event: Event, ticket: Ticket) async { await repository.sendConfirmation(event: event, ticket: ticket) }
}

@MainActor
struct RefreshDailySummaryUseCase {
    let repository: any ReminderRepository
    func callAsFunction() async { await repository.refreshDailySummary() }
}
