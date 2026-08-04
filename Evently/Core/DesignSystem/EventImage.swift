//
//  EventImage.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// `AsyncImage` wrapper with a branded placeholder.
///
/// The seed data uses remote placeholder URLs, so offline (and in previews/tests)
/// the image falls back to a category-tinted gradient with the category icon —
/// keeping cards attractive without a third-party image library.
struct EventImage: View {
    let url: URL?
    var category: EventCategory?
    var contentMode: ContentMode = .fill

    var body: some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                placeholder
            }
        }
    }

    private var placeholder: some View {
        let base = category?.color ?? Theme.Colors.accent
        return ZStack {
            LinearGradient(
                colors: [base.opacity(0.85), base.opacity(0.5)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: category?.iconSystemName ?? "calendar")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
        }
    }
}
