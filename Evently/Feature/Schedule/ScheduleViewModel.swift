//
//  ScheduleViewModel.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Explicit UI state for the Schedule/Agenda screen.
struct ScheduleState: Equatable {
    var isLoading = false
    var sessions: [ScheduleSession] = []
    var selectedDay: Date?
    var errorMessage: String?

    var isEmpty: Bool { sessions.isEmpty }

    /// Distinct days (start-of-day) present in the schedule, sorted.
    func days(calendar: Calendar = .current) -> [Date] {
        let days = Set(sessions.map { calendar.startOfDay(for: $0.startTime) })
        return days.sorted()
    }

    /// Sessions for the selected day (or all days when none is selected).
    func visibleSessions(calendar: Calendar = .current) -> [ScheduleSession] {
        guard let selectedDay else { return sessions }
        return sessions.filter { calendar.isDate($0.startTime, inSameDayAs: selectedDay) }
    }
}

/// Drives the Schedule screen: refreshes sessions from the API into the store,
/// filters by day, and toggles per-session bookmarks offline.
@MainActor
@Observable
final class ScheduleViewModel {
    let eventId: String
    private(set) var state = ScheduleState()

    private let observeSchedule: ObserveEventScheduleUseCase
    private let refreshSchedule: RefreshEventScheduleUseCase
    private let bookmarkSession: BookmarkSessionUseCase

    init(eventId: String, scheduleRepository: any ScheduleRepository) {
        self.eventId = eventId
        self.observeSchedule = ObserveEventScheduleUseCase(repository: scheduleRepository)
        self.refreshSchedule = RefreshEventScheduleUseCase(repository: scheduleRepository)
        self.bookmarkSession = BookmarkSessionUseCase(repository: scheduleRepository)
    }

    func onAppear() async {
        reload()
        if state.isEmpty { state.isLoading = true }
        do {
            try await refreshSchedule(eventId: eventId)
            reload()
        } catch {
            if state.isEmpty {
                state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't load the agenda."
            }
        }
        state.isLoading = false
    }

    func selectDay(_ day: Date?) {
        state.selectedDay = day
    }

    func toggleBookmark(_ session: ScheduleSession) async {
        do {
            try await bookmarkSession(sessionId: session.id, isBookmarked: !session.isBookmarked)
            reload()
        } catch {
            state.errorMessage = (error as? AppError)?.errorDescription ?? "Couldn't update the bookmark."
        }
    }

    private func reload() {
        state.sessions = (try? observeSchedule(eventId: eventId)) ?? []
    }
}
