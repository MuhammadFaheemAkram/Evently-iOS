//
//  AuthSession.swift
//  Evently
//
//  Created by BitFuse on 25/11/2026.
//

import Foundation
import Observation

/// Is someone logged in, and with which tokens? (Phase 9A)
///
/// `RootView` shows the login screen while `isLoggedIn` is false, and the app
/// otherwise. Logging out, or a refresh token the server refuses, flips it,
/// and the whole app is replaced by the login screen: no screen of the
/// previous user can stay on the back stack.
///
/// Unlike Android's DataStore, reading the Keychain is synchronous and quick,
/// so there's no "still loading the tokens" state.
@Observable
final class AuthSession {
    private(set) var tokens: AuthTokens?
    private let store: TokenStore

    var isLoggedIn: Bool { tokens != nil }

    init(store: TokenStore) {
        self.store = store
        self.tokens = store.load()
    }

    /// After login and after every refresh (the refresh token rotates).
    func update(_ tokens: AuthTokens) {
        self.tokens = tokens
        store.save(tokens)
    }

    func signOut() {
        tokens = nil
        store.clear()
    }
}
