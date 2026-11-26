//
//  LoginView.swift
//  Evently
//
//  Created by BitFuse on 25/11/2026.
//

import SwiftUI

/// Log in or sign up (Phase 9A). Shown by `EventlyApp` whenever nobody is
/// logged in: at first launch, after Log out, and when the server refuses
/// the refresh token (the session expired).
struct LoginView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model: AuthViewModel?

    var body: some View {
        Group {
            if let model {
                content(model: model)
            } else {
                LoadingView()
            }
        }
        .task {
            if model == nil {
                model = AuthViewModel(authRepository: environment.authRepository)
            }
        }
    }

    @ViewBuilder
    private func content(model: AuthViewModel) -> some View {
        @Bindable var model = model

        Form {
            Section {
                VStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "ticket.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(Theme.Colors.accent)
                    Text("Evently")
                        .font(.largeTitle.bold())
                    Text(model.isRegisterMode ? "Create your account" : "Log in to your account")
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            Section {
                if model.isRegisterMode {
                    field(error: model.fullNameError) {
                        TextField("Full name", text: $model.fullName)
                            .textContentType(.name)
                    }
                }
                // Plain TextFields: SpendTextField capitalizes sentences,
                // which an email or a password must not get.
                field(error: model.emailError) {
                    TextField("Email", text: $model.email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                field(error: model.passwordError) {
                    SecureField(
                        model.isRegisterMode ? "Password (at least \(AuthViewModel.minPasswordLength) characters)" : "Password",
                        text: $model.password
                    )
                    .textContentType(model.isRegisterMode ? .newPassword : .password)
                }
            } footer: {
                if let message = model.errorMessage {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Theme.Colors.destructive)
                }
            }

            Section {
                if model.isSubmitting {
                    ProgressView().frame(maxWidth: .infinity)
                } else {
                    EButton(model.isRegisterMode ? "Create Account" : "Log In") {
                        Task { await model.submit() }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
            }

            Section {
                Button(model.isRegisterMode ? "Already have an account? Log in" : "New here? Create an account") {
                    model.toggleMode()
                }
                .frame(maxWidth: .infinity)
                .disabled(model.isSubmitting)
                .listRowBackground(Color.clear)
            }
        }
        .disabled(model.isSubmitting)
    }

    /// A field with its error underneath (same styling as `SpendTextField`).
    private func field(error: String?, @ViewBuilder input: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            input()
            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.destructive)
            }
        }
    }
}

#Preview {
    LoginView().environment(AppEnvironment.preview())
}
