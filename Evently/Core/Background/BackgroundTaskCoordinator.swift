//
//  BackgroundTaskCoordinator.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Abstraction over background task registration and scheduling.
///
/// Isolating `BGTaskScheduler` behind this protocol keeps the app testable
/// (a fake records what would be scheduled) and lets the composition root wire
/// the actual work — syncing events and rescheduling reminders — without the
/// coordinator knowing about repositories.
protocol BackgroundTaskCoordinator {
    /// Register launch handlers. Must be called during app launch.
    func registerHandlers()
    /// Ask the system to run an event sync sometime later.
    func scheduleEventSync()
    /// Ask the system to run a reminder refresh sometime later.
    func scheduleReminderRefresh()
}

/// Task identifiers, mirrored in `Info.plist`'s `BGTaskSchedulerPermittedIdentifiers`.
enum BackgroundTaskID {
    static let eventSync = "BitFuse.Evently.eventSync"
    static let reminderRefresh = "BitFuse.Evently.reminderRefresh"
}
