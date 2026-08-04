//
//  AppTab.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// The five primary tabs of the app. Kept as an enum so the tab bar and the
/// `Router`'s per-tab navigation paths stay in sync from a single source.
enum AppTab: String, CaseIterable, Identifiable, Sendable {
    case discover
    case search
    case saved
    case tickets
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .discover: return "Discover"
        case .search: return "Search"
        case .saved: return "Saved"
        case .tickets: return "Tickets"
        case .profile: return "Profile"
        }
    }

    var systemImage: String {
        switch self {
        case .discover: return "sparkles"
        case .search: return "magnifyingglass"
        case .saved: return "heart"
        case .tickets: return "ticket"
        case .profile: return "person.crop.circle"
        }
    }

    /// Root view shown when this tab is selected. Feature screens are
    /// placeholders in Phase 1 and are fleshed out in later phases.
    @MainActor @ViewBuilder
    var rootView: some View {
        switch self {
        case .discover: DiscoverView()
        case .search: SearchView()
        case .saved: SavedView()
        case .tickets: TicketsView()
        case .profile: ProfileView()
        }
    }
}
