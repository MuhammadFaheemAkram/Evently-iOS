//
//  AuthViewModel.swift
//  Evently
//
//  Created by BitFuse on 25/11/2026.
//

import Foundation
import Observation

/// Login and sign-up (Phase 9A), ported from the Android app's AuthViewModel.
///
/// When login succeeds, `AuthSession` flips to logged in and `EventlyApp`
/// swaps this screen for the tabs: no navigation call is needed here.
@MainActor
@Observable
final class AuthViewModel {
    var isRegisterMode = false
    var fullName = "" { didSet { fullNameError = nil; errorMessage = nil } }
    var email = "" { didSet { emailError = nil; errorMessage = nil } }
    var password = "" { didSet { passwordError = nil; errorMessage = nil } }

    private(set) var fullNameError: String?
    private(set) var emailError: String?
    private(set) var passwordError: String?
    /// From the server, e.g. "Incorrect email or password."
    private(set) var errorMessage: String?
    private(set) var isSubmitting = false

    static let minPasswordLength = 8 // the API's rule

    private let authRepository: AuthRepository

    init(authRepository: AuthRepository) {
        self.authRepository = authRepository
    }

    func toggleMode() {
        isRegisterMode.toggle()
        fullName = ""
        password = ""
        fullNameError = nil
        emailError = nil
        passwordError = nil
        errorMessage = nil
    }

    /// Quick checks for instant feedback. The SERVER still validates
    /// everything; these only save a round trip for obvious mistakes.
    /// Returns `false` (and sets the field errors) when something is missing.
    func validate() -> Bool {
        fullNameError = isRegisterMode && fullName.trimmingCharacters(in: .whitespaces).isEmpty ? "Enter your name" : nil
        emailError = email.contains("@") ? nil : "Enter a valid email"
        if password.isEmpty {
            passwordError = "Enter your password"
        } else if isRegisterMode && password.count < Self.minPasswordLength {
            passwordError = "Use at least \(Self.minPasswordLength) characters"
        } else {
            passwordError = nil
        }
        return fullNameError == nil && emailError == nil && passwordError == nil
    }

    func submit() async {
        guard !isSubmitting, validate() else { return }
        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }

        do {
            if isRegisterMode {
                try await authRepository.register(fullName: fullName, email: email, password: password)
            } else {
                try await authRepository.login(email: email, password: password)
            }
        } catch {
            errorMessage = (error as? AppError)?.errorDescription ?? error.localizedDescription
        }
        // On success the app replaces this screen, and its `.task` downloads
        // the data. (A refresh here as well sent every request twice: seen in
        // the server log during the simulator check.)
    }
}
