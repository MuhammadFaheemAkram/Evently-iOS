//
//  ScheduleUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Toggle the bookmark on a schedule session. (Observe/refresh schedule use
/// cases live in `EventDetailSupportUseCases.swift` and are reused here.)
@MainActor
struct BookmarkSessionUseCase {
    let repository: any ScheduleRepository
    func callAsFunction(sessionId: String, isBookmarked: Bool) throws {
        try repository.setBookmark(isBookmarked, sessionId: sessionId)
    }
}
