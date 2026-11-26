//
//  NotificationsView.swift
//  Evently
//
//  Created by BitFuse on 27/11/2026.
//

import SwiftUI

/// Phase 9B: booking confirmations, reminders and cancellations the server
/// sent. Tapping one opens its event.
struct NotificationsView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var viewModel: NotificationsViewModel?

    var body: some View {
        Group {
            if let viewModel {
                content(viewModel)
            } else {
                LoadingView()
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if viewModel == nil {
                viewModel = NotificationsViewModel(inboxRepository: environment.inboxRepository)
            }
            await viewModel?.refresh()
        }
    }

    @ViewBuilder
    private func content(_ viewModel: NotificationsViewModel) -> some View {
        let state = viewModel.state
        if state.isLoading && state.items.isEmpty {
            LoadingView(message: "Loading notifications…")
        } else if let error = state.errorMessage {
            ErrorView(message: error) { Task { await viewModel.refresh() } }
        } else if state.items.isEmpty {
            EmptyStateView(
                title: "Nothing yet",
                message: "Booking confirmations, reminders and cancellations the server sends you appear here.",
                systemImage: "bell"
            )
        } else {
            List(state.items) { item in
                Button {
                    environment.router.push(.eventDetail(eventId: item.eventId))
                } label: {
                    NotificationRow(item: item)
                }
                .buttonStyle(.plain)
            }
            .listStyle(.plain)
            .refreshable { await viewModel.refresh() }
        }
    }
}

private struct NotificationRow: View {
    let item: InboxItem

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text("\(item.kindLabel) · \(NotificationsViewModel.sentAtLabel(item.sentAt))")
                .font(.caption.weight(.medium))
                .foregroundStyle(Theme.Colors.accent)
            Text(item.title)
                .font(.headline)
            Text(item.body)
                .font(.subheadline)
                .foregroundStyle(Theme.Colors.secondaryText)
        }
        .padding(.vertical, Theme.Spacing.xs)
        .contentShape(Rectangle())
    }
}

#Preview {
    NavigationStack {
        NotificationsView()
            .environment(AppEnvironment.preview())
    }
}
