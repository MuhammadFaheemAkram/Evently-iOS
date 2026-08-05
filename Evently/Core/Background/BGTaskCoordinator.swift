//
//  BGTaskCoordinator.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import BackgroundTasks

/// `BackgroundTaskCoordinator` backed by `BGTaskScheduler`.
///
/// The actual work is injected as `@Sendable` async closures by the composition
/// root, so this type stays free of app dependencies. Scheduling is best-effort:
/// submission can fail (e.g. on Simulator) and is intentionally swallowed. The
/// app reschedules on each background entry (via `scenePhase`).
struct BGTaskCoordinator: BackgroundTaskCoordinator {
    /// Runs a lightweight sync (refresh events into the store).
    let eventSync: @Sendable () async -> Void
    /// Runs the heavier reminder refresh (reschedule reminders).
    let reminderRefresh: @Sendable () async -> Void

    func registerHandlers() {
        // Capture the Sendable work closures locally so the launch handlers,
        // which run off the main actor, don't touch main-actor state.
        let eventSync = self.eventSync
        let reminderRefresh = self.reminderRefresh

        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: BackgroundTaskID.eventSync,
            using: nil
        ) { task in
            Self.run(task, work: eventSync)
        }

        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: BackgroundTaskID.reminderRefresh,
            using: nil
        ) { task in
            Self.run(task, work: reminderRefresh)
        }
    }

    func scheduleEventSync() {
        let request = BGAppRefreshTaskRequest(identifier: BackgroundTaskID.eventSync)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60) // ~1h
        try? BGTaskScheduler.shared.submit(request)
    }

    func scheduleReminderRefresh() {
        let request = BGProcessingTaskRequest(identifier: BackgroundTaskID.reminderRefresh)
        request.requiresNetworkConnectivity = false
        request.earliestBeginDate = Date(timeIntervalSinceNow: 4 * 60 * 60) // ~4h
        try? BGTaskScheduler.shared.submit(request)
    }

    /// Run the async work with an expiration handler and report completion.
    ///
    /// `BGTask` isn't `Sendable`, but the system guarantees the handler and its
    /// expiration callback run in a single, coordinated context, so a checked
    /// `nonisolated(unsafe)` capture is safe here.
    nonisolated private static func run(_ task: BGTask, work: @escaping @Sendable () async -> Void) {
        nonisolated(unsafe) let task = task
        let handle = Task {
            await work()
            task.setTaskCompleted(success: true)
        }
        task.expirationHandler = {
            handle.cancel()
            task.setTaskCompleted(success: false)
        }
    }
}
