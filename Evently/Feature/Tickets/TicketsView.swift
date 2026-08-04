//
//  TicketsView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Tickets tab — registered events with upcoming/past tabs and QR placeholders.
///
/// Phase 1 placeholder.
struct TicketsView: View {
    var body: some View {
        PlaceholderScreen(
            title: "Tickets",
            systemImage: "ticket",
            message: "Your RSVPs and tickets will appear here from Phase 5."
        )
        .navigationTitle("Tickets")
    }
}

#Preview {
    NavigationStack {
        TicketsView()
            .environment(AppEnvironment.preview())
    }
}
