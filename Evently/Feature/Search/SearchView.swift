//
//  SearchView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Search tab — debounced search, filters, and recent searches.
///
/// Phase 1 placeholder.
struct SearchView: View {
    var body: some View {
        PlaceholderScreen(
            title: "Search",
            systemImage: "magnifyingglass",
            message: "Debounced search, filters, and recent searches arrive in Phase 4."
        )
        .navigationTitle("Search")
    }
}

#Preview {
    NavigationStack {
        SearchView()
            .environment(AppEnvironment.preview())
    }
}
