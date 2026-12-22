import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var settings: [Setting] = []
    @State private var name = ""
    @State private var description = ""
    @State private var author = ""
    @State private var timeZone = "UTC"
    @State private var weekStart = "monday"
    @State private var error: String?
    @State private var saved = false
    @State private var health = ""

    var body: some View {
        Form {
            if let error { Text(error).foregroundStyle(.red) }
            if saved { Text("Saved.").foregroundStyle(KickdogTheme.success) }
            Section("Workspace") {
                TextField("Name", text: $name)
                TextField("Description", text: $description)
                TextField("Default author", text: $author)
                TextField("Time zone", text: $timeZone)
                    .textInputAutocapitalization(.never)
                Picker("Week start", selection: $weekStart) {
                    Text("Monday").tag("monday")
                    Text("Sunday").tag("sunday")
                }
                Button("Save") { Task { await save() } }
            }
            Section("API") {
                TextField("API URL", text: $session.apiURLString)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                Button("Check connection") { Task { await check() } }
                if !health.isEmpty {
                    Text(health).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Section("Account") {
                if let user = session.user {
                    Text(user.displayName)
                    Text(user.email).foregroundStyle(.secondary)
                }
                Button("Sign out", role: .destructive) {
                    Task { await session.signOut() }
                }
            }
        }
        .navigationTitle("Settings")
        .kickdogScreen()
        .task { await load() }
    }

    private func setting(_ key: String) -> Setting? {
        settings.first { $0.key == key }
    }

    private func load() async {
        session.applyAPIURL()
        do {
            settings = try await session.client.listSettings()
            name = setting("platform-name")?.stringValue ?? "Kickdog"
            description = setting("workspace-description")?.stringValue ?? ""
            author = setting("default-author")?.stringValue ?? ""
            timeZone = setting("timezone")?.stringValue ?? "UTC"
            weekStart = setting("week-start")?.stringValue ?? "monday"
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func save() async {
        saved = false
        error = nil
        session.applyAPIURL()
        do {
            try await patch("platform-name", name)
            try await patch("workspace-description", description)
            try await patch("default-author", author)
            try await patch("timezone", timeZone)
            try await patch("week-start", weekStart)
            await session.refreshWorkspace()
            await load()
            saved = true
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func patch(_ key: String, _ value: String) async throws {
        guard let current = setting(key) else { return }
        _ = try await session.client.updateSetting(key: key, revision: current.revision, value: value)
    }

    private func check() async {
        session.applyAPIURL()
        do {
            let status = try await session.client.health()
            health = status.status == "ok" ? "Connected to the Rust API." : "Unexpected health response."
        } catch {
            health = error.localizedDescription
        }
    }
}
