//
//  FakeOrganizerService.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// JSON-backed implementation of `OrganizerService`.
struct FakeOrganizerService: OrganizerService {
    var loader = BundledJSONLoader()
    var artificialDelay: Duration = .milliseconds(300)
    var shouldThrowError = false

    func organizer(id: String) async throws -> OrganizerDTO {
        if artificialDelay > .zero {
            try await Task.sleep(for: artificialDelay)
        }
        if shouldThrowError { throw AppError.network }

        let organizers = try loader.loadArray("organizers", as: OrganizerDTO.self)
        guard let organizer = organizers.first(where: { $0.id == id }) else {
            throw AppError.notFound
        }
        return organizer
    }
}
