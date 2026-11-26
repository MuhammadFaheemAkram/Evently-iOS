//
//  Router.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Central navigation state for the app.
///
/// Holds the selected tab and an independent `NavigationPath` per tab so that
/// pushing a detail screen in one tab never disturbs another. UI-facing, so it
/// is `@MainActor @Observable` and exposes intents as methods.
@MainActor
@Observable
final class Router {
    var selectedTab: AppTab = .discover

    /// One navigation path per tab. Stored in a dictionary and vended as a
    /// `Binding` so each tab's `NavigationStack` mutates only its own stack.
    private var paths: [AppTab: NavigationPath] = [:]

    init() {}

    func pathBinding(for tab: AppTab) -> Binding<NavigationPath> {
        Binding(
            get: { self.paths[tab] ?? NavigationPath() },
            set: { self.paths[tab] = $0 }
        )
    }

    /// Push a destination onto the currently selected tab's stack.
    func push(_ route: Route) {
        var path = paths[selectedTab] ?? NavigationPath()
        path.append(route)
        paths[selectedTab] = path
    }

    /// Push a destination onto a specific tab's stack.
    func push(_ route: Route, on tab: AppTab) {
        var path = paths[tab] ?? NavigationPath()
        path.append(route)
        paths[tab] = path
    }

    func pop() {
        guard var path = paths[selectedTab], !path.isEmpty else { return }
        path.removeLast()
        paths[selectedTab] = path
    }

    func popToRoot() {
        paths[selectedTab] = NavigationPath()
    }

    /// Switch tabs and reset that tab to its root — used by deep links and
    /// cross-tab actions (e.g. "view my new ticket" after an RSVP).
    /// Phase 9A: back to Discover with every stack empty, when someone logs
    /// in or out (no screen of the previous user may stay on a back stack).
    func reset() {
        paths = [:]
        selectedTab = .discover
    }

    func switchTo(_ tab: AppTab) {
        selectedTab = tab
    }
}
