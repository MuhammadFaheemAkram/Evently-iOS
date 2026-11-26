//
//  RootView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI
import SwiftData

/// Root shell of the app.
///
/// Hosts the primary `TabView` and gives every tab its own `NavigationStack`
/// bound to a per-tab path in the `Router`. Detail screens are pushed via the
/// type-safe `Route` enum and are never tab roots (see `00-CONVENTIONS.md` §3).
/// Phase 9A: the SESSION GATE. Nobody logged in → the login screen;
/// otherwise the tabs. Logging out (or a refresh token the server refuses)
/// flips `isLoggedIn` and the whole tab hierarchy goes.
struct RootView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        Group {
            if environment.authSession.isLoggedIn {
                TabsView()
                    .task {
                        // The cache is shown at once; this brings it up to date.
                        // Offline, the cached data simply stays.
                        try? await environment.refreshFromServer()
                    }
            } else {
                LoginView()
            }
        }
        .onChange(of: environment.authSession.isLoggedIn) {
            environment.router.reset()
        }
        .modelContainer(environment.modelContainer)
        .preferredColorScheme(environment.settings.theme.colorScheme)
    }
}

private struct TabsView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        @Bindable var router = environment.router

        TabView(selection: $router.selectedTab) {
            ForEach(AppTab.allCases) { tab in
                TabRootView(router: router, tab: tab)
                    .tabItem { Label(tab.title, systemImage: tab.systemImage) }
                    .tag(tab)
            }
        }
    }
}

/// A single tab's navigation stack. The stack's root view and pushed
/// destinations are both resolved from the `AppTab` / `Route` enums so the
/// navigation graph stays declarative and type-safe.
private struct TabRootView: View {
    @Bindable var router: Router
    let tab: AppTab

    var body: some View {
        NavigationStack(path: router.pathBinding(for: tab)) {
            tab.rootView
                .navigationDestination(for: Route.self) { route in
                    RouteDestinationView(route: route)
                }
        }
    }
}

#Preview {
    RootView()
        .environment(AppEnvironment.preview())
}
