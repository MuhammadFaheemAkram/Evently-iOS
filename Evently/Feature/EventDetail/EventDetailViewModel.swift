//
//  EventDetailViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Explicit UI state for the Event Detail screen.
struct EventDetailState: Equatable {
    var isLoading = false
    var event: Event?
    var organizer: Organizer?
    var schedulePreview: [ScheduleSession] = []
    var isReminderOn = false
    var errorMessage: String?
    /// Phase 9B: "● Live: updates as people book", "…retrying in 6 s", or nil.
    var liveLabel: String?
}

/// Drives the Event Detail screen.
///
/// Shows cached detail immediately, then refreshes the event, its organizer, and
/// a short agenda preview from the API. Save is applied to the store and
/// re-read so the toggle reflects the source of truth.
///
/// Phase 9B: while the screen is visible, `watchLive()` keeps the seats left
/// and the attendee count current over Server-Sent Events.
@MainActor
@Observable
final class EventDetailViewModel {
    let eventId: String
    private(set) var state = EventDetailState()

    private let getEventDetail: GetEventDetailUseCase
    private let refreshEventDetail: RefreshEventDetailUseCase
    private let getOrganizer: GetOrganizerUseCase
    private let observeSchedule: ObserveEventScheduleUseCase
    private let refreshSchedule: RefreshEventScheduleUseCase
    private let saveEvent: SaveEventUseCase
    private let unsaveEvent: UnsaveEventUseCase
    private let requestAuthorization: RequestNotificationAuthorizationUseCase
    private let scheduleReminder: ScheduleEventReminderUseCase
    private let cancelReminder: CancelEventReminderUseCase
    private let isReminderScheduled: IsReminderScheduledUseCase
    private let watchLiveSeats: WatchLiveSeatsUseCase

    /// Number of sessions shown in the agenda preview on detail.
    private let previewSessionCount = 3

    init(
        eventId: String,
        eventRepository: any EventRepository,
        savedEventRepository: any SavedEventRepository,
        organizerRepository: any OrganizerRepository,
        scheduleRepository: any ScheduleRepository,
        reminderRepository: any ReminderRepository,
        liveSeatsRepository: any LiveSeatsRepository
    ) {
        self.eventId = eventId
        self.watchLiveSeats = WatchLiveSeatsUseCase(repository: liveSeatsRepository)
        self.getEventDetail = GetEventDetailUseCase(repository: eventRepository)
        self.refreshEventDetail = RefreshEventDetailUseCase(repository: eventRepository)
        self.getOrganizer = GetOrganizerUseCase(repository: organizerRepository)
        self.observeSchedule = ObserveEventScheduleUseCase(repository: scheduleRepository)
        self.refreshSchedule = RefreshEventScheduleUseCase(repository: scheduleRepository)
        self.saveEvent = SaveEventUseCase(repository: savedEventRepository)
        self.unsaveEvent = UnsaveEventUseCase(repository: savedEventRepository)
        self.requestAuthorization = RequestNotificationAuthorizationUseCase(repository: reminderRepository)
        self.scheduleReminder = ScheduleEventReminderUseCase(repository: reminderRepository)
        self.cancelReminder = CancelEventReminderUseCase(repository: reminderRepository)
        self.isReminderScheduled = IsReminderScheduledUseCase(repository: reminderRepository)
    }

    func onAppear() async {
        state.event = try? getEventDetail(id: eventId)
        if state.event == nil { state.isLoading = true }
        state.isReminderOn = await isReminderScheduled(eventId: eventId)
        await refresh()
        state.isLoading = false
    }

    func refresh() async {
        state.errorMessage = nil
        do {
            try await refreshEventDetail(id: eventId)
            state.event = try getEventDetail(id: eventId)

            // Phase 9A: the detail response already carries the full organizer
            // (bio, event count); no extra request is needed for this screen.
            state.organizer = state.event?.organizer

            try? await refreshSchedule(eventId: eventId)
            let sessions = (try? observeSchedule(eventId: eventId)) ?? []
            state.schedulePreview = Array(sessions.prefix(previewSessionCount))
        } catch AppError.notFound {
            // Phase 9A: cancelled or unpublished on the server; the cached
            // copy was removed too, so nothing stale stays on screen.
            state.event = nil
            state.errorMessage = AppError.notFound.errorDescription
        } catch {
            // If we have cached detail we stay usable; only surface the error
            // when there's nothing to show.
            if state.event == nil {
                state.errorMessage = (error as? AppError)?.errorDescription
                    ?? "We couldn't load this event."
            }
        }
    }

    /// Phase 9B: runs for as long as the screen's `.task` runs, i.e. while
    /// the screen is visible. SwiftUI cancels that task when the screen goes
    /// away (back, or RSVP pushed on top), which ends the loop and closes the
    /// connection. (Android: the stream is part of `uiState`, collected with
    /// `WhileSubscribed(5_000)`.)
    func watchLive() async {
        for await status in watchLiveSeats(eventId: eventId) {
            state.liveLabel = status.label
            // The repository wrote the new numbers into the cache: re-read.
            if status == .live, let fresh = try? getEventDetail(id: eventId) {
                state.event = fresh
            }
        }
    }

    func toggleSave() async {
        guard let event = state.event else { return }
        do {
            if event.isSaved {
                try await unsaveEvent(eventId: event.id)
            } else {
                try await saveEvent(eventId: event.id)
            }
            state.event = try getEventDetail(id: eventId)
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't update saved events."
        }
    }

    /// Schedule or cancel a local reminder for this event. Requests notification
    /// authorization the first time the user opts in.
    func setReminder(_ isOn: Bool) async {
        guard let event = state.event else { return }
        state.isReminderOn = isOn
        if isOn {
            _ = await requestAuthorization()
            await scheduleReminder(for: event)
            // Reflect what actually got scheduled (e.g. past events won't).
            state.isReminderOn = await isReminderScheduled(eventId: eventId)
        } else {
            await cancelReminder(eventId: eventId)
            state.isReminderOn = false
        }
    }
}
