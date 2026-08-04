//
//  ProfileView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Profile tab — user details, counts, and an entry point to Settings.
///
/// Phase 1 placeholder that demonstrates pushing the `.settings` route.
struct ProfileView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        PlaceholderScreen(
            title: "Profile",
            systemImage: "person.crop.circle",
            message: "Your profile, RSVP and saved counts arrive in Phase 6."
        ) {
            EButton("Open Settings", systemImage: "gearshape", style: .secondary) {
                environment.router.push(.settings)
            }
        }
        .navigationTitle("Profile")
    }
}

#Preview {
    NavigationStack {
        ProfileView()
            .environment(AppEnvironment.preview())
    }
}
