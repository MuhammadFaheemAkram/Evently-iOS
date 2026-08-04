//
//  Clock.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Abstraction over "what time is it now".
///
/// Injecting a clock instead of calling `Date()` directly lets time-dependent
/// logic (reminders, "starts in 2h", upcoming vs. past tickets) be tested
/// deterministically with a fixed clock. The module declares its own `Clock`,
/// which shadows the standard library's within Evently.
protocol Clock: Sendable {
    var now: Date { get }
}

/// Production clock backed by the system time.
nonisolated struct SystemClock: Clock {
    init() {}
    var now: Date { Date() }
}

/// Deterministic clock for tests and previews.
nonisolated struct FixedClock: Clock {
    let now: Date
    init(now: Date) { self.now = now }
}
