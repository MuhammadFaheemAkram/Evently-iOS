//
//  AppEnvironment.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// The single composition root for the app.
///
/// Every dependency (navigation, clock, and — in later phases — services,
/// repositories, and stores) is constructed here and handed down through the
/// SwiftUI environment. This is the one place that knows how to assemble the
/// app, which keeps features free of `import`-level coupling and makes them
/// trivial to test with fakes.
@MainActor
@Observable
final class AppEnvironment {
    let router: Router
    let clock: any Clock

    init(router: Router = Router(), clock: any Clock = SystemClock()) {
        self.router = router
        self.clock = clock
    }

    /// Production assembly used by the running app.
    static func live() -> AppEnvironment {
        AppEnvironment()
    }

    /// Lightweight assembly for SwiftUI previews and tests.
    static func preview() -> AppEnvironment {
        AppEnvironment()
    }
}
