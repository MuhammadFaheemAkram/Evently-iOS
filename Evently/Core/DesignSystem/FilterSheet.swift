//
//  FilterSheet.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Bottom sheet for refining a search: category, date range, price, location,
/// and RSVP status. Edits a local draft and only commits on "Apply".
struct FilterSheet: View {
    let initial: EventFilters
    let onApply: (EventFilters) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draft: EventFilters

    init(initial: EventFilters, onApply: @escaping (EventFilters) -> Void) {
        self.initial = initial
        self.onApply = onApply
        _draft = State(initialValue: initial)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Category") {
                    Picker("Category", selection: $draft.category) {
                        Text("Any").tag(Optional<EventCategory>.none)
                        ForEach(EventCategory.allCases) { category in
                            Label(category.displayName, systemImage: category.iconSystemName)
                                .tag(Optional(category))
                        }
                    }
                }

                Section("Date") {
                    Picker("Date", selection: $draft.dateRange) {
                        ForEach(DateRangeFilter.allCases) { range in
                            Text(range.displayName).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Price") {
                    Picker("Price", selection: $draft.priceType) {
                        Text("Any").tag(Optional<PriceType>.none)
                        Text("Free").tag(Optional(PriceType.free))
                        Text("Paid").tag(Optional(PriceType.paid))
                    }
                    .pickerStyle(.segmented)
                }

                Section("Location") {
                    Picker("Location", selection: $draft.isOnline) {
                        Text("Any").tag(Optional<Bool>.none)
                        Text("Online").tag(Optional(true))
                        Text("In person").tag(Optional(false))
                    }
                    .pickerStyle(.segmented)
                }

                Section("RSVP status") {
                    Picker("RSVP status", selection: $draft.rsvpStatus) {
                        ForEach(RsvpStatusFilter.allCases) { status in
                            Text(status.displayName).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reset") { draft = EventFilters() }
                        .disabled(!draft.isActive)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Apply") {
                        onApply(draft)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            FilterSheet(initial: EventFilters()) { _ in }
        }
}
