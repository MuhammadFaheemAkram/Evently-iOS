//
//  EventCategory+Theme.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// UI-only styling for categories. Lives in the design system (not the domain)
/// so the domain layer stays free of SwiftUI.
extension EventCategory {
    var color: Color {
        switch self {
        case .technology: return .blue
        case .business: return .indigo
        case .design: return .pink
        case .sports: return .green
        case .education: return .orange
        case .music: return .purple
        case .community: return .teal
        case .health: return .red
        }
    }
}
