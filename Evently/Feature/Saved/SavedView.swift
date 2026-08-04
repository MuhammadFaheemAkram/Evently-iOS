//
//  SavedView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Saved tab — favourited events, available offline from SwiftData.
///
/// Phase 1 placeholder.
struct SavedView: View {
    var body: some View {
        PlaceholderScreen(
            title: "Saved",
            systemImage: "heart",
            message: "Events you save will be available offline here from Phase 4."
        )
        .navigationTitle("Saved")
    }
}

#Preview {
    NavigationStack {
        SavedView()
            .environment(AppEnvironment.preview())
    }
}
