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
    @State private var showClearCacheConfirm = false
    @State private var showResetConfirm = false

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
                    demoDataRepository: environment.demoDataRepository,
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

            Section("Data") {
                Button("Clear cache") { showClearCacheConfirm = true }
                Button("Reset demo data", role: .destructive) { showResetConfirm = true }
            }

            Section("About") {
                LabeledContent("App", value: "Evently")
                LabeledContent("Version", value: viewModel.appVersion)
            }
        }
        .confirmationDialog(
            "Clear cached data?",
            isPresented: $showClearCacheConfirm,
            titleVisibility: .visible
        ) {
            Button("Clear cache", role: .destructive) { viewModel.clearCache() }
        } message: {
            Text("Removes recent searches and cached agendas. Your saved events and tickets are kept.")
        }
        .confirmationDialog(
            "Reset demo data?",
            isPresented: $showResetConfirm,
            titleVisibility: .visible
        ) {
            Button("Reset everything", role: .destructive) { viewModel.resetDemoData() }
        } message: {
            Text("Wipes all local data and restores the original demo events, tickets, and profile.")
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
