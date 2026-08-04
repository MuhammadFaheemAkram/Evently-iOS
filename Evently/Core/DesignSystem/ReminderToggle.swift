//
//  ReminderToggle.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Toggle for opting into an event reminder. The visual/interaction contract is
/// finalized here; actual local-notification scheduling is wired behind
/// `NotificationScheduler` in Phase 7.
struct ReminderToggle: View {
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Remind me")
                        .font(.subheadline.weight(.semibold))
                    Text("Get a notification before this event starts")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
            } icon: {
                Image(systemName: "bell.badge")
                    .foregroundStyle(Theme.Colors.accent)
            }
        }
        .tint(Theme.Colors.accent)
        .padding(Theme.Spacing.md)
        .eventlyCard()
    }
}

#Preview {
    struct Wrapper: View {
        @State private var on = true
        var body: some View { ReminderToggle(isOn: $on).padding() }
    }
    return Wrapper()
}
