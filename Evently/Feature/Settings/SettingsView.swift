//
//  SettingsView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Settings: appearance (this phone), notifications, reminder time and
/// preferred city (the account, Phase 9B), and Log Out.
struct SettingsView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var viewModel: SettingsViewModel?
    @State private var showLogoutConfirm = false

    var body: some View {
        Group {
            if let viewModel {
                form(viewModel)
            } else {
                LoadingView()
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // Phase 9B, measured in the simulator: Log Out (on THIS screen)
            // makes SwiftUI build the screen once more while the tabs are torn
            // down, and that copy's task ran logged out: GET /settings went
            // out without a token (401). A screen that leaves no request for
            // a user who has gone.
            guard environment.authSession.isLoggedIn else { return }
            if viewModel == nil {
                viewModel = SettingsViewModel(
                    settingsRepository: environment.settingsRepository,
                    authRepository: environment.authRepository,
                    reminderRepository: environment.reminderRepository
                )
            }
            await viewModel?.onAppear()
        }
    }

    private func form(_ viewModel: SettingsViewModel) -> some View {
        Form {
            Section("Appearance") {
                Picker("Theme", selection: Binding(
                    get: { viewModel.settings.theme },
                    set: { viewModel.setTheme($0) }
                )) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.displayName).tag(theme)
                    }
                }
            }

            // Phase 9B: these three are saved to the account on the server.
            Section {
                Toggle("Event reminders", isOn: Binding(
                    get: { viewModel.notificationsEnabled },
                    set: { newValue in Task { await viewModel.setNotificationsEnabled(newValue) } }
                ))
                Picker("Remind me", selection: Binding(
                    get: { viewModel.reminderLead },
                    set: { newValue in Task { await viewModel.setReminderLead(newValue) } }
                )) {
                    ForEach(ReminderLeadTime.allCases) { lead in
                        Text(lead.displayName).tag(lead)
                    }
                }
                .disabled(!viewModel.notificationsEnabled)
            } header: {
                Text("Notifications")
            } footer: {
                Text("Saved to your account: the server uses them for confirmations and reminders. Changing the time also moves reminders already scheduled for your tickets.")
            }

            Section {
                HStack {
                    TextField("Preferred city", text: Binding(
                        get: { viewModel.cityDraft },
                        set: { viewModel.editCity($0) }
                    ))
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)
                    .onSubmit { Task { await viewModel.saveCity() } }

                    if viewModel.canSaveCity {
                        Button("Save") { Task { await viewModel.saveCity() } }
                            .buttonStyle(.borderless)
                    } else if viewModel.isSavingCity {
                        ProgressView()
                    }
                }
            } header: {
                Text("Preferences")
            } footer: {
                if let cityError = viewModel.cityError {
                    Text(cityError).foregroundStyle(Theme.Colors.destructive)
                } else {
                    Text("Leave it empty to clear it.")
                }
            }

            Section("Account") {
                Button(role: .destructive) {
                    showLogoutConfirm = true
                } label: {
                    Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                }
                .disabled(viewModel.isLoggingOut)
            }

            Section("About") {
                LabeledContent("App", value: "Evently")
                LabeledContent("Version", value: viewModel.appVersion)
                LabeledContent("Server", value: APIConfiguration.baseURL.host() ?? "")
            }
        }
        .confirmationDialog(
            "Log out of Evently?",
            isPresented: $showLogoutConfirm,
            titleVisibility: .visible
        ) {
            Button("Log Out", role: .destructive) { Task { await viewModel.logOut() } }
        } message: {
            Text("Your tickets and saved events stay on the server. This device's copy is removed.")
        }
        .alert(
            "Couldn't save",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.acknowledgeError() } }
            )
        ) {
            Button("OK") { viewModel.acknowledgeError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .alert(
            "Done",
            isPresented: Binding(
                get: { viewModel.statusMessage != nil },
                set: { if !$0 { viewModel.acknowledgeStatus() } }
            )
        ) {
            Button("OK") { viewModel.acknowledgeStatus() }
        } message: {
            Text(viewModel.statusMessage ?? "")
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
            .environment(AppEnvironment.preview())
    }
}
