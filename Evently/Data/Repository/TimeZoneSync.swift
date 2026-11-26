//
//  TimeZoneSync.swift
//  Evently
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation

/// Phase 9B: keeps the user's time zone ON THE SERVER equal to the PHONE's.
///
/// The server writes its notification texts in the user's zone ("Mon 07 Dec,
/// 18:00", backend Phase 6). Only sign-up sent the phone's zone, so an
/// account made elsewhere (the seeded demo user was UTC) got texts hours off
/// from what the app showed. Android 8B found it on the emulator; SpendWise
/// 8B had the same problem with its month boundaries.
///
/// Called from every profile refresh (so also right after login, when the
/// app downloads the profile), which also picks up travelling.
struct TimeZoneSync {
    let api: EventlyAPI

    /// Returns the updated user, or the given one when nothing had to change.
    func syncIfNeeded(_ user: UserDTO, phoneZone: String = TimeZone.current.identifier) async throws -> UserDTO {
        guard user.timeZone != phoneZone else { return user } // the usual case: no request
        return try await api.updateTimeZone(phoneZone)
    }
}
