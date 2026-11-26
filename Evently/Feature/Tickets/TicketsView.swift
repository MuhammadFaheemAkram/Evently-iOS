//
//  TicketsView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Tickets tab: booked tickets split into Upcoming / Past, each with a scannable
/// QR and a cancel action.
struct TicketsView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var viewModel: TicketsViewModel?

    var body: some View {
        Group {
            if let viewModel {
                TicketsContent(viewModel: viewModel, router: environment.router)
            } else {
                LoadingView()
            }
        }
        .navigationTitle("Tickets")
        .task {
            if viewModel == nil {
                viewModel = TicketsViewModel(
                    ticketRepository: environment.ticketRepository,
                    eventRepository: environment.eventRepository,
                    rsvpRepository: environment.rsvpRepository,
                    clock: environment.clock
                )
            }
            await viewModel?.onAppear()
        }
    }
}

private struct TicketsContent: View {
    let viewModel: TicketsViewModel
    let router: Router

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            Picker("Tickets", selection: Binding(
                get: { viewModel.state.selectedTab },
                set: { viewModel.selectTab($0) }
            )) {
                ForEach(TicketTab.allCases) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, Theme.Spacing.lg)

            let items = viewModel.visibleItems
            if items.isEmpty {
                EmptyStateView(
                    title: viewModel.state.selectedTab == .upcoming ? "No upcoming tickets" : "No past tickets",
                    message: viewModel.state.selectedTab == .upcoming
                        ? "RSVP to an event and your ticket will appear here."
                        : "Events you've attended will show up here.",
                    systemImage: "ticket"
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: Theme.Spacing.lg) {
                        ForEach(items) { item in
                            TicketCard(
                                ticket: item.ticket,
                                event: item.event,
                                // Only a valid ticket can be cancelled (Phase 9A).
                                onCancel: item.ticket.isActive ? { Task { await viewModel.cancel(item) } } : nil,
                                onOpenEvent: { router.push(.eventDetail(eventId: item.ticket.eventId)) }
                            )
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.lg)
                    .padding(.bottom, Theme.Spacing.lg)
                }
            }
        }
        .padding(.top, Theme.Spacing.sm)
    }
}

#Preview {
    NavigationStack {
        TicketsView()
            .environment(AppEnvironment.preview())
    }
}
