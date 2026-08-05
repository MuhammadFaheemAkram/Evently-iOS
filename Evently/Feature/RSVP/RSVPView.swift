//
//  RSVPView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// RSVP flow: choose a ticket type, add an optional note, and confirm. On
/// success a one-shot effect navigates to the Tickets tab.
struct RSVPView: View {
    @Environment(AppEnvironment.self) private var environment
    let eventId: String
    @State private var viewModel: RSVPViewModel?

    var body: some View {
        Group {
            if let viewModel {
                RSVPContent(viewModel: viewModel, router: environment.router)
            } else {
                LoadingView()
            }
        }
        .navigationTitle("RSVP")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if viewModel == nil {
                viewModel = RSVPViewModel(
                    eventId: eventId,
                    eventRepository: environment.eventRepository,
                    rsvpRepository: environment.rsvpRepository,
                    profileRepository: environment.profileRepository,
                    reminderRepository: environment.reminderRepository
                )
            }
            await viewModel?.onAppear()
        }
    }
}

private struct RSVPContent: View {
    let viewModel: RSVPViewModel
    let router: Router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                if let event = viewModel.state.event {
                    eventSummary(event)
                }
                ticketTypeSection
                noteSection
                if let error = viewModel.state.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(Theme.Colors.destructive)
                        .padding(.horizontal, Theme.Spacing.lg)
                }
            }
            .padding(.vertical, Theme.Spacing.lg)
        }
        .safeAreaInset(edge: .bottom) { confirmBar }
        .onChange(of: viewModel.state.bookedTicket?.id) { _, newValue in
            guard newValue != nil else { return }
            // One-shot navigate-to-ticket effect.
            viewModel.acknowledgeBooking()
            router.popToRoot()
            router.switchTo(.tickets)
        }
    }

    private func eventSummary(_ event: Event) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            EventImage(url: event.bannerURL, category: event.category)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.headline)
                    .lineLimit(2)
                Label(RelativeTime.dayAndTime(event.startTime), systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .padding(Theme.Spacing.md)
        .eventlyCard()
        .padding(.horizontal, Theme.Spacing.lg)
    }

    private var ticketTypeSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Ticket type")
                .font(.headline)
                .padding(.horizontal, Theme.Spacing.lg)

            VStack(spacing: Theme.Spacing.sm) {
                ForEach(TicketType.allCases) { type in
                    ticketOption(type)
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
        }
    }

    private func ticketOption(_ type: TicketType) -> some View {
        let isSelected = viewModel.state.selectedTicketType == type
        return Button {
            viewModel.selectTicketType(type)
        } label: {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: type.iconSystemName)
                    .foregroundStyle(isSelected ? Theme.Colors.accent : Theme.Colors.secondaryText)
                    .frame(width: 24)
                Text(type.displayName)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.Colors.primaryText)
                Spacer()
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isSelected ? Theme.Colors.accent : Theme.Colors.tertiaryText)
            }
            .padding(Theme.Spacing.md)
            .background(isSelected ? Theme.Colors.accent.opacity(0.1) : Theme.Colors.secondaryBackground)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .stroke(isSelected ? Theme.Colors.accent : .clear, lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private var noteSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Note for the organizer (optional)")
                .font(.headline)
                .padding(.horizontal, Theme.Spacing.lg)
            TextField(
                "Dietary needs, accessibility, questions…",
                text: Binding(
                    get: { viewModel.state.attendeeNote },
                    set: { viewModel.updateNote($0) }
                ),
                axis: .vertical
            )
            .lineLimit(2...4)
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            .padding(.horizontal, Theme.Spacing.lg)
        }
    }

    private var confirmBar: some View {
        EButton(
            "Confirm RSVP",
            systemImage: "checkmark.circle.fill",
            isLoading: viewModel.state.isSubmitting,
            isEnabled: viewModel.state.canSubmit
        ) {
            Task { await viewModel.submit() }
        }
        .padding(Theme.Spacing.lg)
        .background(.ultraThinMaterial)
    }
}

#Preview {
    NavigationStack {
        RSVPView(eventId: "evt-1")
            .environment(AppEnvironment.preview())
    }
}
