//
//  ScheduleView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Schedule/Agenda: sessions grouped and filterable by day, each bookmarkable.
struct ScheduleView: View {
    @Environment(AppEnvironment.self) private var environment
    let eventId: String
    @State private var viewModel: ScheduleViewModel?

    var body: some View {
        Group {
            if let viewModel {
                ScheduleContent(viewModel: viewModel)
            } else {
                LoadingView()
            }
        }
        .navigationTitle("Agenda")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if viewModel == nil {
                viewModel = ScheduleViewModel(
                    eventId: eventId,
                    scheduleRepository: environment.scheduleRepository
                )
            }
            await viewModel?.onAppear()
        }
    }
}

private struct ScheduleContent: View {
    let viewModel: ScheduleViewModel

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE d MMM"
        return formatter
    }()

    var body: some View {
        let state = viewModel.state

        if state.isLoading && state.isEmpty {
            LoadingView(message: "Loading agenda…")
        } else if let error = state.errorMessage, state.isEmpty {
            ErrorView(message: error) { Task { await viewModel.onAppear() } }
        } else if state.isEmpty {
            EmptyStateView(
                title: "No agenda yet",
                message: "This event hasn't published a schedule.",
                systemImage: "list.bullet.rectangle"
            )
        } else {
            VStack(spacing: Theme.Spacing.md) {
                dayFilter
                sessionList
            }
            .padding(.top, Theme.Spacing.sm)
        }
    }

    private var dayFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.sm) {
                CategoryChip(title: "All days", isSelected: viewModel.state.selectedDay == nil) {
                    viewModel.selectDay(nil)
                }
                ForEach(viewModel.state.days(), id: \.self) { day in
                    CategoryChip(
                        title: Self.dayFormatter.string(from: day),
                        isSelected: isSelected(day)
                    ) {
                        viewModel.selectDay(day)
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
        }
    }

    private var sessionList: some View {
        ScrollView {
            LazyVStack(spacing: Theme.Spacing.md) {
                ForEach(viewModel.state.visibleSessions()) { session in
                    ScheduleSessionCard(session: session) {
                        Task { await viewModel.toggleBookmark(session) }
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.bottom, Theme.Spacing.lg)
        }
    }

    private func isSelected(_ day: Date) -> Bool {
        guard let selected = viewModel.state.selectedDay else { return false }
        return Calendar.current.isDate(day, inSameDayAs: selected)
    }
}

#Preview {
    NavigationStack {
        ScheduleView(eventId: "evt-1")
            .environment(AppEnvironment.preview())
    }
}
