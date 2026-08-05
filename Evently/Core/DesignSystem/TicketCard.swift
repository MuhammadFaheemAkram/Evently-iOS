//
//  TicketCard.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// A booked-ticket card: event facts on the left, a scannable QR on the right,
/// styled like a real ticket stub with a dashed divider.
struct TicketCard: View {
    let ticket: Ticket
    let event: Event?
    var onCancel: (() -> Void)?
    var onOpenEvent: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            header

            DashedLine()
                .stroke(style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
                .foregroundStyle(Theme.Colors.separator)
                .frame(height: 1)

            HStack(alignment: .top, spacing: Theme.Spacing.md) {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    labeled("Attendee", ticket.userName)
                    Badge(text: ticket.ticketType.displayName, systemImage: ticket.ticketType.iconSystemName, tint: Theme.Colors.accent, filled: true)
                    labeled("Ticket", String(ticket.id.prefix(8)).uppercased())
                }
                Spacer(minLength: 0)
                QRCodeView(text: ticket.qrCodeText, size: 96)
            }

            if let onCancel {
                EButton("Cancel RSVP", systemImage: "xmark.circle", style: .destructive, action: onCancel)
            }
        }
        .padding(Theme.Spacing.lg)
        .eventlyCard()
        .contentShape(Rectangle())
        .onTapGesture { onOpenEvent?() }
    }

    private var header: some View {
        HStack(spacing: Theme.Spacing.md) {
            if let event {
                EventImage(url: event.bannerURL, category: event.category)
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(event?.title ?? "Event")
                    .font(.headline)
                    .lineLimit(2)
                if let event {
                    Label(RelativeTime.dayAndTime(event.startTime), systemImage: "calendar")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                    Label(event.location.displayLabel, systemImage: event.location.isOnline ? "wifi" : "mappin.and.ellipse")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func labeled(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label.uppercased())
                .font(.caption2)
                .foregroundStyle(Theme.Colors.tertiaryText)
            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.Colors.primaryText)
        }
    }
}

/// A horizontal line shape, used with a dashed stroke for the ticket divider.
private struct DashedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.width, y: rect.midY))
        return path
    }
}

#Preview {
    TicketCard(
        ticket: Ticket(
            id: "ticket-abc12345",
            eventId: "evt-1",
            userName: "Alex Morgan",
            ticketType: .vip,
            qrCodeText: "EVENTLY-evt-1-ABCD1234",
            createdAt: .now
        ),
        event: PreviewSamples.event,
        onCancel: {}
    )
    .padding()
}
