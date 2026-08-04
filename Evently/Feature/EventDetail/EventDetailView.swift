//
//  EventDetailView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Event detail — banner, organizer, RSVP entry, agenda/organizer previews.
///
/// Phase 1 placeholder that demonstrates onward routing to RSVP, schedule, and
/// organizer screens.
struct EventDetailView: View {
    @Environment(AppEnvironment.self) private var environment
    let eventId: String

    var body: some View {
        PlaceholderScreen(
            title: "Event Detail",
            systemImage: "calendar",
            message: "Full details for event \"\(eventId)\" arrive in Phase 3."
        ) {
            EButton("RSVP", systemImage: "checkmark.circle") {
                environment.router.push(.rsvp(eventId: eventId))
            }
            EButton("View schedule", systemImage: "list.bullet.rectangle", style: .secondary) {
                environment.router.push(.schedule(eventId: eventId))
            }
            EButton("View organizer", systemImage: "building.2", style: .secondary) {
                environment.router.push(.organizer(organizerId: "sample-organizer"))
            }
        }
        .navigationTitle("Event")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        EventDetailView(eventId: "sample")
            .environment(AppEnvironment.preview())
    }
}
