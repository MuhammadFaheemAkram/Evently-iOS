//
//  SearchView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Search tab: debounced search across title/organizer/location, a filter
/// sheet, and persisted recent searches.
struct SearchView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var viewModel: SearchViewModel?
    @State private var showFilters = false

    var body: some View {
        Group {
            if let viewModel {
                SearchContent(
                    viewModel: viewModel,
                    router: environment.router,
                    showFilters: $showFilters
                )
            } else {
                LoadingView()
            }
        }
        .navigationTitle("Search")
        .task {
            if viewModel == nil {
                viewModel = SearchViewModel(
                    searchRepository: environment.searchRepository,
                    savedEventRepository: environment.savedEventRepository,
                    clock: environment.clock
                )
            }
            viewModel?.onAppear()
        }
    }
}

private struct SearchContent: View {
    let viewModel: SearchViewModel
    let router: Router
    @Binding var showFilters: Bool

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            searchBar
            resultsArea
        }
        .padding(.top, Theme.Spacing.sm)
        .sheet(isPresented: $showFilters) {
            FilterSheet(initial: viewModel.state.filters) { filters in
                viewModel.applyFilters(filters)
            }
        }
    }

    // MARK: - Search bar + filter button

    private var searchBar: some View {
        HStack(spacing: Theme.Spacing.sm) {
            SearchField(
                text: Binding(
                    get: { viewModel.state.query },
                    set: { viewModel.queryChanged($0) }
                ),
                placeholder: "Search events, organizers, cities",
                onSubmit: { Task { await viewModel.submit() } }
            )

            Button {
                showFilters = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(viewModel.state.filters.isActive ? .white : Theme.Colors.primaryText)
                    .padding(Theme.Spacing.sm + 2)
                    .background(viewModel.state.filters.isActive ? Theme.Colors.accent : Theme.Colors.secondaryBackground)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                    .overlay(alignment: .topTrailing) {
                        if viewModel.state.filters.activeCount > 0 {
                            Text("\(viewModel.state.filters.activeCount)")
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                                .padding(4)
                                .background(Theme.Colors.destructive, in: Circle())
                                .offset(x: 6, y: -6)
                        }
                    }
            }
            .accessibilityLabel("Filters")
        }
        .padding(.horizontal, Theme.Spacing.lg)
    }

    // MARK: - Results / recents / states

    @ViewBuilder
    private var resultsArea: some View {
        let state = viewModel.state

        if state.showsRecents {
            recentSearches
        } else if state.isSearching && state.results.isEmpty {
            LoadingView(message: "Searching…")
        } else if let error = state.errorMessage, state.results.isEmpty {
            ErrorView(message: error) { Task { await viewModel.performSearch() } }
        } else if state.hasSearched && state.results.isEmpty {
            EmptyStateView(
                title: "No results",
                message: "Try different keywords or adjust your filters.",
                systemImage: "magnifyingglass"
            )
        } else {
            resultsList
        }
    }

    private var resultsList: some View {
        ScrollView {
            LazyVStack(spacing: Theme.Spacing.md) {
                ForEach(viewModel.state.results) { event in
                    EventCard(
                        event: event,
                        onOpen: { router.push(.eventDetail(eventId: event.id)) },
                        onToggleSave: { Task { await viewModel.toggleSave(event) } }
                    )
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.vertical, Theme.Spacing.sm)
        }
    }

    @ViewBuilder
    private var recentSearches: some View {
        if viewModel.state.recentSearches.isEmpty {
            EmptyStateView(
                title: "Search Evently",
                message: "Find events by title, organizer, or city. Your recent searches will show up here.",
                systemImage: "magnifyingglass"
            )
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    HStack {
                        Text("Recent")
                            .font(.headline)
                        Spacer()
                        Button("Clear") { viewModel.clearRecents() }
                            .font(.subheadline)
                    }
                    .padding(.horizontal, Theme.Spacing.lg)

                    ForEach(viewModel.state.recentSearches, id: \.self) { term in
                        Button {
                            Task { await viewModel.selectRecent(term) }
                        } label: {
                            HStack(spacing: Theme.Spacing.md) {
                                Image(systemName: "clock.arrow.circlepath")
                                    .foregroundStyle(Theme.Colors.secondaryText)
                                Text(term)
                                    .foregroundStyle(Theme.Colors.primaryText)
                                Spacer()
                                Image(systemName: "arrow.up.left")
                                    .foregroundStyle(Theme.Colors.tertiaryText)
                            }
                            .padding(.horizontal, Theme.Spacing.lg)
                            .padding(.vertical, Theme.Spacing.sm)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, Theme.Spacing.sm)
            }
        }
    }
}

#Preview {
    NavigationStack {
        SearchView()
            .environment(AppEnvironment.preview())
    }
}
