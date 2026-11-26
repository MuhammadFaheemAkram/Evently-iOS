//
//  SettingsView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Settings: appearance, notifications, reminder time, preferred city, and
/// demo-data maintenance.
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
            if viewModel == nil {
                viewModel = SettingsViewModel(
                    settingsRepository: environment.settingsRepository,
                    authRepository: environment.authRepository,
                    reminderRepository: environment.reminderRepository
                )
            }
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

            Section("Notifications") {
                Toggle("Event reminders", isOn: Binding(
                    get: { viewModel.settings.notificationsEnabled },
                    set: { viewModel.setNotificationsEnabled($0) }
                ))
                Picker("Remind me", selection: Binding(
                    get: { viewModel.settings.reminderLead },
                    set: { viewModel.setReminderLead($0) }
                )) {
                    ForEach(ReminderLeadTime.allCases) { lead in
                        Text(lead.displayName).tag(lead)
                    }
                }
                .disabled(!viewModel.settings.notificationsEnabled)
            }

            Section("Preferences") {
                TextField("Preferred city", text: Binding(
                    get: { viewModel.settings.preferredCity },
                    set: { viewModel.setPreferredCity($0) }
                ))
                .textInputAutocapitalization(.words)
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
