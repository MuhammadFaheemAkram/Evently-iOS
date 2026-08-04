//
//  RSVPView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// RSVP flow — ticket type selection, confirmation, and navigate-to-ticket.
///
/// Phase 1 placeholder.
struct RSVPView: View {
    let eventId: String

    var body: some View {
        PlaceholderScreen(
            title: "RSVP",
            systemImage: "checkmark.seal",
            message: "Ticket selection and booking for event \"\(eventId)\" arrive in Phase 5."
        )
        .navigationTitle("RSVP")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        RSVPView(eventId: "sample")
            .environment(AppEnvironment.preview())
    }
}
