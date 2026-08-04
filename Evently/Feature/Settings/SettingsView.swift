//
//  SettingsView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Settings — appearance, notifications, reminder time, preferred city, and
/// demo-data management.
///
/// Phase 1 placeholder.
struct SettingsView: View {
    var body: some View {
        PlaceholderScreen(
            title: "Settings",
            systemImage: "gearshape",
            message: "Appearance, notifications, and demo-data controls arrive in Phase 6."
        )
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
            .environment(AppEnvironment.preview())
    }
}
