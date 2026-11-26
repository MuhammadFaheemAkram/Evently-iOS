//
//  RouteDestinationView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Resolves a `Route` value into its destination screen.
///
/// Keeping the switch in one place means `navigationDestination(for:)` stays a
/// single line in every stack, and adding a new route is a compile-time-checked
/// change here. Screens are placeholders in Phase 1.
struct RouteDestinationView: View {
    let route: Route

    var body: some View {
        switch route {
        case let .eventDetail(eventId):
            EventDetailView(eventId: eventId)
        case let .rsvp(eventId):
            RSVPView(eventId: eventId)
        case let .organizer(organizerId):
            OrganizerView(organizerId: organizerId)
        case let .schedule(eventId):
            ScheduleView(eventId: eventId)
        case .settings:
            SettingsView()
        case .notifications:
            NotificationsView()
        }
    }
}
