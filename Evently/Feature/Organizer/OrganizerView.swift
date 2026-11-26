//
//  OrganizerView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Organizer profile: logo, bio, total events, and the organizer's events list.
struct OrganizerView: View {
    @Environment(AppEnvironment.self) private var environment
    let organizerId: String
    @State private var viewModel: OrganizerViewModel?

    var body: some View {
        Group {
            if let viewModel {
                OrganizerContent(viewModel: viewModel, router: environment.router)
            } else {
                LoadingView()
            }
        }
        .navigationTitle("Organizer")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if viewModel == nil {
                viewModel = OrganizerViewModel(
                    organizerId: organizerId,
                    organizerRepository: environment.organizerRepository,
                    savedEventRepository: environment.savedEventRepository
                )
            }
            await viewModel?.onAppear()
        }
    }
}

private struct OrganizerContent: View {
    let viewModel: OrganizerViewModel
    let router: Router

    var body: some View {
        let state = viewModel.state

        if state.isLoading && state.organizer == nil {
            LoadingView(message: "Loading organizer…")
        } else if let error = state.errorMessage, state.organizer == nil {
            ErrorView(message: error) { Task { await viewModel.onAppear() } }
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    if let organizer = state.organizer {
                        header(organizer)
                    }
                    eventsSection
                }
                .padding(.vertical, Theme.Spacing.lg)
            }
        }
    }

    private func header(_ organizer: Organizer) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            AsyncImage(url: organizer.avatarURL) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    Circle()
                        .fill(Theme.Colors.accent.opacity(0.2))
                        .overlay(Image(systemName: "building.2.fill").font(.title).foregroundStyle(Theme.Colors.accent))
                }
            }
            .frame(width: 88, height: 88)
            .clipShape(Circle())

            Text(organizer.name)
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Badge(text: "\(organizer.totalEvents) events", systemImage: "calendar", tint: Theme.Colors.accent)

            Text(organizer.bio)
                .font(.subheadline)
                .foregroundStyle(Theme.Colors.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Theme.Spacing.lg)
    }

    @ViewBuilder
    private var eventsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Events")
                .font(.title3.bold())
                .padding(.horizontal, Theme.Spacing.lg)

            if viewModel.state.events.isEmpty {
                EmptyStateView(
                    title: "No events",
                    message: "This organizer has no events yet.",
                    systemImage: "calendar"
                )
                .frame(height: 180)
            } else {
                LazyVStack(spacing: Theme.Spacing.md) {
                    ForEach(viewModel.state.events) { event in
                        EventCard(
                            event: event,
                            onOpen: { router.push(.eventDetail(eventId: event.id)) },
                            onToggleSave: { Task { await viewModel.toggleSave(event) } }
                        )
                    }
                }
                .padding(.horizontal, Theme.Spacing.lg)
            }
        }
    }
}

#Preview {
    NavigationStack {
        OrganizerView(organizerId: "org-1")
            .environment(AppEnvironment.preview())
    }
}
