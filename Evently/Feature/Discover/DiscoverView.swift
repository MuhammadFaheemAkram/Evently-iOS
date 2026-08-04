//
//  DiscoverView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Discover tab — featured carousel, upcoming list, and category filter.
///
/// Phase 1 placeholder: shows the shell and demonstrates that type-safe
/// routing works end-to-end by pushing a sample event detail.
struct DiscoverView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        PlaceholderScreen(
            title: "Discover",
            systemImage: "sparkles",
            message: "Featured and upcoming events will appear here in Phase 3."
        ) {
            EButton("Preview a sample event", systemImage: "arrow.forward") {
                environment.router.push(.eventDetail(eventId: "sample"))
            }
        }
        .navigationTitle("Discover")
    }
}

#Preview {
    NavigationStack {
        DiscoverView()
            .environment(AppEnvironment.preview())
    }
}
