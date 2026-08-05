//
//  EventlyApp.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Application entry point.
///
/// The composition root (`AppEnvironment`) is created once here and injected
/// into the SwiftUI environment so that every screen resolves its dependencies
/// through a single, testable seam rather than reaching for globals.
@main
struct EventlyApp: App {
    @State private var environment: AppEnvironment
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let environment = AppEnvironment.bootstrapEnvironment()
        _environment = State(initialValue: environment)
        // BGTaskScheduler handlers must be registered before launch completes.
        if !AppEnvironment.isRunningTests {
            environment.backgroundCoordinator.registerHandlers()
        }
    }

    var body: some Scene {
        WindowGroup {
            // Under unit tests the host app must not spin up the real UI or seed
            // the on-disk store — tests own their own in-memory environments, and
            // a concurrent main-actor bootstrap would race their SwiftData work.
            if AppEnvironment.isRunningTests {
                Color.clear
            } else {
                RootView()
                    .environment(environment)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            // When the app goes to the background, ask the system to run our
            // sync/reminder tasks later.
            if phase == .background {
                environment.backgroundCoordinator.scheduleEventSync()
                environment.backgroundCoordinator.scheduleReminderRefresh()
            }
        }
    }
}
