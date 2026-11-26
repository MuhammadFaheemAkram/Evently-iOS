//
//  LiveStatus.swift
//  Evently
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation

/// Phase 9B: the state of the live "seats left" connection, for the UI.
///
/// The NUMBERS don't travel here: they are written into SwiftData, and the
/// screen re-reads the event when the status says `.live`. So Discover and
/// the other screens show the new numbers too, even after this one closes.
enum LiveStatus: Equatable, Sendable {
    case connecting
    /// Connected; an update just arrived.
    case live
    /// The connection dropped; the next attempt starts in `delaySeconds`.
    case reconnecting(delaySeconds: Int)
    /// For good (event cancelled, live updates off on the server).
    case ended(reason: String)

    /// The small line under "seats left"; nil = show nothing. Same texts as Android.
    var label: String? {
        switch self {
        case .connecting: return nil
        case .live: return "● Live: updates as people book"
        case let .reconnecting(seconds): return "Live updates paused, retrying in \(seconds) s"
        case let .ended(reason): return reason
        }
    }
}
