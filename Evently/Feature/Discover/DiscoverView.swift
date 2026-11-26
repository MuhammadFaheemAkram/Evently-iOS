//
//  DiscoverView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Discover tab: featured carousel, category filter, and the upcoming list —
/// offline-first with pull-to-refresh and save/unsave.
struct DiscoverView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var viewModel: DiscoverViewModel?

    var body: some View {
        Group {
            if let viewModel {
                DiscoverContent(viewModel: viewModel, router: environment.router)
            } else {
                LoadingView()
            }
        }
        .navigationTitle("Discover")
        .task {
            if viewModel == nil {
                viewModel = DiscoverViewModel(
                    eventRepository: environment.eventRepository,
                    savedEventRepository: environment.savedEventRepository
                )
            }
            await viewModel?.onAppear()
        }
    }
}

private struct DiscoverContent: View {
    let viewModel: DiscoverViewModel
    let router: Router

    var body: some View {
        let state = viewModel.state

        if state.isLoading && state.isEmpty {
            LoadingView(message: "Loading events…")
        } else if let error = state.errorMessage, state.isEmpty {
            ErrorView(message: error) { Task { await viewModel.refresh() } }
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    searchEntry
                    featuredSection
                    categoryRow
                    upcomingSection
                }
                .padding(.vertical, Theme.Spacing.md)
            }
            .refreshable { await viewModel.refresh() }
        }
    }

    // MARK: - Sections

    private var searchEntry: some View {
        Button {
            router.switchTo(.search)
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "magnifyingglass")
                Text("Search events")
                Spacer()
            }
            .foregroundStyle(Theme.Colors.secondaryText)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm + 2)
            .background(Theme.Colors.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.Spacing.lg)
    }

    @ViewBuilder
    private var featuredSection: some View {
        if !viewModel.state.featured.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                sectionHeader("Featured")
                TabView {
                    ForEach(viewModel.state.featured) { event in
                        FeaturedEventCard(
                            event: event,
                            onOpen: { open(event) },
                            onToggleSave: { Task { await viewModel.toggleSave(event) } }
                        )
                        .padding(.horizontal, Theme.Spacing.lg)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .automatic))
                .frame(height: 224)
            }
        }
    }

    private var categoryRow: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionHeader("Browse by category")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.sm) {
                    CategoryChip(
                        title: "All",
                        isSelected: viewModel.state.selectedCategory == nil
                    ) {
                        viewModel.selectCategory(nil)
                    }
                    ForEach(EventCategory.allCases) { category in
                        CategoryChip(
                            title: category.displayName,
                            systemImage: category.iconSystemName,
                            isSelected: viewModel.state.selectedCategory == category
                        ) {
                            viewModel.selectCategory(category)
                        }
                    }
                }
                .padding(.horizontal, Theme.Spacing.lg)
            }
        }
    }

    @ViewBuilder
    private var upcomingSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            sectionHeader(viewModel.state.selectedCategory?.displayName ?? "Upcoming")

            if viewModel.state.upcoming.isEmpty {
                EmptyStateView(
                    title: "No events here yet",
                    message: "Try a different category or pull to refresh.",
                    systemImage: "calendar"
                )
                .frame(height: 220)
            } else {
                LazyVStack(spacing: Theme.Spacing.md) {
                    ForEach(viewModel.state.upcoming) { event in
                        EventCard(
                            event: event,
                            onOpen: { open(event) },
                            onToggleSave: { Task { await viewModel.toggleSave(event) } }
                        )
                        .contextMenu {
                            Button {
                                Task { await viewModel.toggleSave(event) }
                            } label: {
                                Label(event.isSaved ? "Remove from saved" : "Save", systemImage: event.isSaved ? "heart.slash" : "heart")
                            }
                            Button {
                                router.push(.rsvp(eventId: event.id))
                            } label: {
                                Label("RSVP", systemImage: "checkmark.circle")
                            }
                        }
                    }
                }
                .padding(.horizontal, Theme.Spacing.lg)
            }

            // Phase 9B: a failed refresh or "Load more" while events are on
            // screen (Android: a snackbar).
            if let error = viewModel.state.errorMessage, !viewModel.state.isEmpty {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(Theme.Colors.destructive)
                    .padding(.horizontal, Theme.Spacing.lg)
            }

            // Phase 9B: the next page of upcoming events, with the server's cursor.
            if viewModel.state.canLoadMore {
                EButton(
                    viewModel.state.isLoadingMore ? "Loading…" : "Load more",
                    systemImage: "arrow.down.circle",
                    style: .secondary,
                    isLoading: viewModel.state.isLoadingMore,
                    isEnabled: !viewModel.state.isLoadingMore
                ) {
                    Task { await viewModel.loadMore() }
                }
                .padding(.horizontal, Theme.Spacing.lg)
            }
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.title3.bold())
            .padding(.horizontal, Theme.Spacing.lg)
    }

    private func open(_ event: Event) {
        router.push(.eventDetail(eventId: event.id))
    }
}

#Preview {
    NavigationStack {
        DiscoverView()
            .environment(AppEnvironment.preview())
    }
}
