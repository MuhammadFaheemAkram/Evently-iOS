//
//  ProfileView.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import SwiftUI

/// Profile tab: the user, their RSVP and saved counts, edit, and entries to
/// Notifications (Phase 9B) and Settings.
struct ProfileView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var viewModel: ProfileViewModel?
    @State private var showEdit = false

    var body: some View {
        Group {
            if let viewModel {
                content(viewModel)
            } else {
                LoadingView()
            }
        }
        .navigationTitle("Profile")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    environment.router.push(.settings)
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")
            }
        }
        .task {
            if viewModel == nil {
                viewModel = ProfileViewModel(
                    profileRepository: environment.profileRepository,
                    ticketRepository: environment.ticketRepository,
                    savedEventRepository: environment.savedEventRepository
                )
            }
            await viewModel?.onAppear()
        }
    }

    private func content(_ viewModel: ProfileViewModel) -> some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.xl) {
                header(viewModel)
                statsRow(viewModel)
                VStack(spacing: Theme.Spacing.sm) {
                    EButton("Edit profile", systemImage: "pencil", style: .secondary) {
                        showEdit = true
                    }
                    // Phase 9B: what the server sent this user.
                    EButton("Notifications", systemImage: "bell", style: .secondary) {
                        environment.router.push(.notifications)
                    }
                }
                .padding(.horizontal, Theme.Spacing.lg)
            }
            .padding(.vertical, Theme.Spacing.xl)
        }
        .sheet(isPresented: $showEdit) {
            if let profile = viewModel.state.profile {
                EditProfileView(profile: profile) { name, email in
                    Task { await viewModel.save(name: name) }
                }
            }
        }
    }

    private func header(_ viewModel: ProfileViewModel) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            AsyncImage(url: viewModel.state.profile?.avatarURL) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    Circle()
                        .fill(Theme.Colors.accent.opacity(0.2))
                        .overlay(Image(systemName: "person.fill").font(.largeTitle).foregroundStyle(Theme.Colors.accent))
                }
            }
            .frame(width: 96, height: 96)
            .clipShape(Circle())

            VStack(spacing: 2) {
                Text(viewModel.state.profile?.name ?? "—")
                    .font(.title2.bold())
                Text(viewModel.state.profile?.email ?? "")
                    .font(.subheadline)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }
        }
    }

    private func statsRow(_ viewModel: ProfileViewModel) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            statTile(value: viewModel.state.rsvpCount, label: "RSVPs", systemImage: "ticket")
            statTile(value: viewModel.state.savedCount, label: "Saved", systemImage: "heart")
        }
        .padding(.horizontal, Theme.Spacing.lg)
    }

    private func statTile(value: Int, label: String, systemImage: String) -> some View {
        VStack(spacing: Theme.Spacing.xs) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(Theme.Colors.accent)
            Text("\(value)")
                .font(.title2.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(Theme.Colors.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(Theme.Spacing.lg)
        .eventlyCard()
    }
}

/// Sheet for editing the user's name and email.
private struct EditProfileView: View {
    let profile: UserProfile
    let onSave: (_ name: String, _ email: String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var email: String

    init(profile: UserProfile, onSave: @escaping (String, String) -> Void) {
        self.profile = profile
        self.onSave = onSave
        _name = State(initialValue: profile.name)
        _email = State(initialValue: profile.email)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                }
                Section {
                    // Phase 9A: the email is the login; the server keeps it read-only.
                    LabeledContent("Email", value: email)
                        .foregroundStyle(Theme.Colors.secondaryText)
                } header: {
                    Text("Email")
                } footer: {
                    Text("Your email is your login and can't be changed here.")
                }
            }
            .navigationTitle("Edit profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(name, email)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ProfileView()
            .environment(AppEnvironment.preview())
    }
}
