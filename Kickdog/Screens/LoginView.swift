import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var email = ""
    @State private var password = ""
    @State private var displayName = ""
    @State private var creating = false
    @State private var busy = false
    @State private var message: String?
    @State private var showServer = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Each account keeps its own wiki, todos, notes, habits, goals, bundles, modules, and settings.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if creating {
                    Section("New account") {
                        TextField("Display name", text: $displayName)
                            .textContentType(.nickname)
                        TextField("Email", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .accessibilityIdentifier("email")
                        SecureField("Password (at least 8 characters)", text: $password)
                            .textContentType(.newPassword)
                            .accessibilityIdentifier("password")
                    }
                } else {
                    Section("Sign in") {
                        TextField("Email", text: $email)
                            .textContentType(.username)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .accessibilityIdentifier("email")
                        SecureField("Password", text: $password)
                            .textContentType(.password)
                            .accessibilityIdentifier("password")
                    }
                }
                if let message {
                    Section { Text(message).foregroundStyle(KickdogTheme.danger) }
                }
                Section {
                    Button(creating ? "Create account" : "Sign in") {
                        Task { await submit() }
                    }
                    .disabled(busy || email.isEmpty || password.count < 8)
                    Button(creating ? "Have an account? Sign in" : "Need an account? Create one") {
                        creating.toggle()
                        message = nil
                    }
                }
                Section("Server") {
                    Button(showServer ? "Hide API URL" : "API URL") { showServer.toggle() }
                    if showServer {
                        TextField("https://…", text: $session.apiURLString)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.URL)
                            .autocorrectionDisabled()
                        Text("This is the same Kickdog API the web app uses.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Kickdog")
            .kickdogScreen()
        }
    }

    private func submit() async {
        busy = true
        message = nil
        defer { busy = false }
        do {
            if creating {
                try await session.register(email: email, password: password, displayName: displayName)
            } else {
                try await session.signIn(email: email, password: password)
            }
        } catch {
            message = error.localizedDescription
        }
    }
}
