//
//  ScheduleView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Schedule/Agenda — sessions with speakers, day filter, and bookmarking.
///
/// Phase 1 placeholder.
struct ScheduleView: View {
    let eventId: String

    var body: some View {
        PlaceholderScreen(
            title: "Schedule",
            systemImage: "list.bullet.rectangle",
            message: "The agenda for event \"\(eventId)\" arrives in Phase 5."
        )
        .navigationTitle("Schedule")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        ScheduleView(eventId: "sample")
            .environment(AppEnvironment.preview())
    }
}
