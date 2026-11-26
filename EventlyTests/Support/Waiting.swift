//
//  Waiting.swift
//  EventlyTests
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation

/// Phase 9B: waits (up to `timeout`) until `condition` is true, checking
/// every 10 ms. For work that runs on its own, like a live stream started
/// with `Task { await viewModel.watchLive() }`. Returns false on timeout.
@MainActor
func waitUntil(timeout: Duration = .seconds(3), _ condition: () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + timeout
    while !condition() {
        if clock.now > deadline { return false }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return true
}
