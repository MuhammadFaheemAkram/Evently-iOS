//
//  SavedView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Saved tab: favorited events read from SwiftData, available offline, with
/// swipe-to-remove and tap-to-open.
struct SavedView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var viewModel: SavedViewModel?

    var body: some View {
        Group {
            if let viewModel {
                SavedContent(viewModel: viewModel, router: environment.router)
            } else {
                LoadingView()
            }
        }
        .navigationTitle("Saved")
        .task {
            if viewModel == nil {
                viewModel = SavedViewModel(savedEventRepository: environment.savedEventRepository)
            }
            viewModel?.onAppear()
        }
    }
}

private struct SavedContent: View {
    let viewModel: SavedViewModel
    let router: Router

    var body: some View {
        if viewModel.state.isEmpty {
            EmptyStateView(
                title: "No saved events",
                message: "Tap the heart on any event to save it here for offline access.",
                systemImage: "heart"
            )
        } else {
            ScrollView {
                LazyVStack(spacing: Theme.Spacing.md) {
                    ForEach(viewModel.state.events) { event in
                        EventCard(
                            event: event,
                            onOpen: { router.push(.eventDetail(eventId: event.id)) },
                            onToggleSave: { Task { await viewModel.remove(event) } }
                        )
                        .contextMenu {
                            Button(role: .destructive) {
                                Task { await viewModel.remove(event) }
                            } label: {
                                Label("Remove", systemImage: "heart.slash")
                            }
                        }
                    }
                }
                .padding(Theme.Spacing.lg)
            }
        }
    }
}

#Preview {
    NavigationStack {
        SavedView()
            .environment(AppEnvironment.preview())
    }
}
