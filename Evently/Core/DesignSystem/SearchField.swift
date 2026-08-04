//
//  SearchField.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// A rounded search field used on Discover and Search.
///
/// Kept as a component (rather than a bare `TextField`) so the icon, clear
/// button, and styling stay consistent wherever search appears.
struct SearchField: View {
    @Binding var text: String
    var placeholder: String = "Search events"
    var onSubmit: (() -> Void)?

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.Colors.secondaryText)

            TextField(placeholder, text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit { onSubmit?() }

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.Colors.tertiaryText)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm + 2)
        .background(Theme.Colors.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
    }
}

#Preview {
    struct PreviewWrapper: View {
        @State private var text = ""
        var body: some View {
            SearchField(text: $text).padding()
        }
    }
    return PreviewWrapper()
}
