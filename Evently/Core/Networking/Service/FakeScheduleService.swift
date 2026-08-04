//
//  FakeScheduleService.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// JSON-backed implementation of `ScheduleService`.
struct FakeScheduleService: ScheduleService {
    var loader = BundledJSONLoader()
    var artificialDelay: Duration = .milliseconds(300)
    var shouldThrowError = false

    func schedule(eventId: String) async throws -> [ScheduleSessionDTO] {
        if artificialDelay > .zero {
            try await Task.sleep(for: artificialDelay)
        }
        if shouldThrowError { throw AppError.network }

        return try loader.loadArray("schedule", as: ScheduleSessionDTO.self)
            .filter { $0.eventId == eventId }
            .sorted { $0.startTime < $1.startTime }
    }
}
