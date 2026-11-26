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
                    reminderRepository: environment.reminderRepository,
                    liveSeatsRepository: environment.liveSeatsRepository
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
        // Phase 9B: live seats while the form is visible.
        .task { await viewModel.watchLive() }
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

    /// Phase 9A: the event's REAL ticket types, with price and seats left;
    /// a sold-out one is shown but can't be chosen.
    private var ticketTypeSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Ticket type")
                .font(.headline)
                .padding(.horizontal, Theme.Spacing.lg)
            // Phase 9B: the seat counts below update while this form is open.
            if let liveLabel = viewModel.state.liveLabel {
                Text(liveLabel)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.Colors.accent)
                    .padding(.horizontal, Theme.Spacing.lg)
            }

            VStack(spacing: Theme.Spacing.sm) {
                if viewModel.state.options.isEmpty {
                    Text("No tickets are on sale for this event.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
                ForEach(viewModel.state.options) { option in
                    ticketOption(option)
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
        }
    }

    private func ticketOption(_ option: TicketOption) -> some View {
        let isSelected = viewModel.state.selectedOptionId == option.id
        return Button {
            viewModel.selectOption(option)
        } label: {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: option.type.iconSystemName)
                    .foregroundStyle(isSelected ? Theme.Colors.accent : Theme.Colors.secondaryText)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(option.type.displayName) · \(option.priceLabel)")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.Colors.primaryText)
                    Text(option.isSoldOut ? "Sold out" : "\(option.seatsLeft) seats left")
                        .font(.caption)
                        .foregroundStyle(option.isSoldOut ? Theme.Colors.destructive : Theme.Colors.secondaryText)
                }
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
            .opacity(option.isSoldOut ? 0.5 : 1)
        }
        .buttonStyle(.plain)
        .disabled(option.isSoldOut)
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
