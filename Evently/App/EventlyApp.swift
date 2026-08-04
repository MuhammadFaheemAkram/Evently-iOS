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
    @State private var environment = AppEnvironment.live()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(environment)
        }
    }
}
