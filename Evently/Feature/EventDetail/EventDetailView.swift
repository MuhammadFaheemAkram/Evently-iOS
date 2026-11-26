//
//  EventDetailView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Event Detail: banner, key facts, organizer preview, description, reminder
/// toggle, agenda preview, and the RSVP call-to-action.
struct EventDetailView: View {
    @Environment(AppEnvironment.self) private var environment
    let eventId: String
    @State private var viewModel: EventDetailViewModel?

    var body: some View {
        Group {
            if let viewModel {
                EventDetailContent(
                    viewModel: viewModel,
                    router: environment.router,
                    now: environment.clock.now
                )
            } else {
                LoadingView()
            }
        }
        .navigationTitle("Event")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if viewModel == nil {
                viewModel = EventDetailViewModel(
                    eventId: eventId,
                    eventRepository: environment.eventRepository,
                    savedEventRepository: environment.savedEventRepository,
                    organizerRepository: environment.organizerRepository,
                    scheduleRepository: environment.scheduleRepository,
                    reminderRepository: environment.reminderRepository,
                    liveSeatsRepository: environment.liveSeatsRepository
                )
            }
            await viewModel?.onAppear()
        }
    }
}

private struct EventDetailContent: View {
    let viewModel: EventDetailViewModel
    let router: Router
    let now: Date

    var body: some View {
        content
            // Phase 9B: live seats while this screen is visible; cancelled
            // (connection closed) when it disappears.
            .task { await viewModel.watchLive() }
    }

    @ViewBuilder
    private var content: some View {
        let state = viewModel.state

        if state.isLoading && state.event == nil {
            LoadingView(message: "Loading event…")
        } else if let error = state.errorMessage, state.event == nil {
            ErrorView(message: error) { Task { await viewModel.refresh() } }
        } else if let event = state.event {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    banner(event)
                    VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                        header(event)
                        facts(event)
                        if let organizer = state.organizer {
                            OrganizerRow(organizer: organizer) {
                                router.push(.organizer(organizerId: organizer.id))
                            }
                        }
                        about(event)
                        reminder
                        agenda
                    }
                    .padding(.horizontal, Theme.Spacing.lg * 2)
                }
                .padding(.bottom, Theme.Spacing.lg)
            }
            .safeAreaInset(edge: .bottom) { bottomBar(event) }
        } else {
            EmptyStateView(
                title: "Event unavailable",
                message: "We couldn't find this event.",
                systemImage: "calendar.badge.exclamationmark"
            )
        }
    }

    // MARK: - Sections

    private func banner(_ event: Event) -> some View {
        EventImage(url: event.bannerURL, category: event.category)
            .frame(height: 240)
            .frame(maxWidth: .infinity)
            .clipped()
            .overlay(alignment: .topTrailing) {
                SaveButton(isSaved: event.isSaved) { Task { await viewModel.toggleSave() } }
                    .padding(Theme.Spacing.md)
            }
    }

    private func header(_ event: Event) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(spacing: Theme.Spacing.xs) {
                Badge(text: event.category.displayName, systemImage: event.category.iconSystemName, tint: event.category.color)
                Badge(
                    text: event.priceType.displayName,
                    tint: event.priceType == .free ? Theme.Colors.success : Theme.Colors.accent,
                    filled: true
                )
                if event.location.isOnline {
                    Badge(text: "Online", systemImage: "wifi", tint: .teal)
                }
            }
            Text(event.title)
                .font(.title.bold())
            Text(RelativeTime.relative(event.startTime, to: now))
                .font(.subheadline)
                .foregroundStyle(Theme.Colors.accent)
        }
    }

    private func facts(_ event: Event) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            factRow(icon: "calendar", text: RelativeTime.dayAndTime(event.startTime))
            factRow(icon: event.location.isOnline ? "wifi" : "mappin.and.ellipse", text: event.location.displayLabel)
            if let address = event.address, !address.isEmpty, !event.location.isOnline {
                factRow(icon: "map", text: address) // Phase 9A: from the detail
            }
            factRow(icon: "person.2", text: "\(event.attendeeCount.formatted()) going")
            // Phase 9A: the server's count, across all ticket types.
            factRow(icon: "chair", text: event.seatsLeft > 0 ? "\(event.seatsLeft.formatted()) seats left" : "Sold out")
            if let liveLabel = viewModel.state.liveLabel {
                Text(liveLabel) // Phase 9B
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.Colors.accent)
                    .accessibilityIdentifier("event-detail-live-label")
            }
        }
    }

    private func factRow(icon: String, text: String) -> some View {
        Label(text, systemImage: icon)
            .font(.subheadline)
            .foregroundStyle(Theme.Colors.secondaryText)
    }

    private func about(_ event: Event) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("About")
                .font(.headline)
            Text(event.description)
                .font(.body)
                .foregroundStyle(Theme.Colors.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var reminder: some View {
        ReminderToggle(isOn: Binding(
            get: { viewModel.state.isReminderOn },
            set: { newValue in Task { await viewModel.setReminder(newValue) } }
        ))
    }

    @ViewBuilder
    private var agenda: some View {
        if !viewModel.state.schedulePreview.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                HStack {
                    Text("Agenda")
                        .font(.headline)
                    Spacer()
                    Button("See all") {
                        router.push(.schedule(eventId: viewModel.eventId))
                    }
                    .font(.subheadline.weight(.semibold))
                }
                VStack(spacing: 0) {
                    ForEach(viewModel.state.schedulePreview) { session in
                        SessionRow(session: session)
                        if session.id != viewModel.state.schedulePreview.last?.id {
                            Divider()
                        }
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .eventlyCard()
            }
        }
    }

    private func bottomBar(_ event: Event) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            EButton(
                event.isRsvped ? "You're going" : "RSVP",
                systemImage: event.isRsvped ? "checkmark.circle.fill" : "checkmark.circle"
            ) {
                router.push(.rsvp(eventId: event.id))
            }
        }
        .padding(Theme.Spacing.lg)
        .background(.ultraThinMaterial)
    }
}

#Preview {
    NavigationStack {
        EventDetailView(eventId: "evt-1")
            .environment(AppEnvironment.preview())
    }
}
