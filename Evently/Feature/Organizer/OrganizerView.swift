//
//  OrganizerView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Organizer profile — logo, bio, total events, and the organizer's events.
///
/// Phase 1 placeholder.
struct OrganizerView: View {
    let organizerId: String

    var body: some View {
        PlaceholderScreen(
            title: "Organizer",
            systemImage: "building.2",
            message: "Profile for organizer \"\(organizerId)\" arrives in Phase 6."
        )
        .navigationTitle("Organizer")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        OrganizerView(organizerId: "sample-organizer")
            .environment(AppEnvironment.preview())
    }
}
