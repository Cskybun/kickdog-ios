import Foundation
import SwiftUI

@MainActor
final class SessionStore: ObservableObject {
    static let defaultAPIURL = "https://kickdog.92-242-188-203.sslip.io"
    private static let apiURLKey = "kickdog.apiURL"

    @Published var user: Account?
    @Published var apiURLString: String
    @Published var bootstrapping = true
    @Published var lastError: String?
    @Published var timeZoneIdentifier = "UTC"
    @Published var weekStart = "monday"
    @Published var workspaceName = "Kickdog"

    private(set) var client: APIClient

    init() {
        let stored = UserDefaults.standard.string(forKey: Self.apiURLKey) ?? Self.defaultAPIURL
        apiURLString = stored
        let url = URL(string: stored) ?? URL(string: Self.defaultAPIURL)!
        client = APIClient(baseURL: url, token: KeychainStore.loadToken())
    }

    var today: String { CalendarDay.today(timeZone: timeZoneIdentifier) }

    func bootstrap() async {
        bootstrapping = true
        defer { bootstrapping = false }
        guard client.token != nil else { return }
        do {
            user = try await client.me()
            await refreshWorkspace()
        } catch {
            KeychainStore.deleteToken()
            client.token = nil
            user = nil
        }
    }

    func signIn(email: String, password: String) async throws {
        applyAPIURL()
        let session = try await client.login(email: email, password: password)
        KeychainStore.saveToken(session.token)
        client.token = session.token
        user = session.user
        await refreshWorkspace()
    }

    func register(email: String, password: String, displayName: String) async throws {
        applyAPIURL()
        let session = try await client.register(email: email, password: password, displayName: displayName)
        KeychainStore.saveToken(session.token)
        client.token = session.token
        user = session.user
        await refreshWorkspace()
    }

    func signOut() async {
        try? await client.logout()
        KeychainStore.deleteToken()
        client.token = nil
        user = nil
    }

    func applyAPIURL() {
        let trimmed = apiURLString.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        apiURLString = trimmed
        UserDefaults.standard.set(trimmed, forKey: Self.apiURLKey)
        if let url = URL(string: trimmed) {
            client.baseURL = url
        }
    }

    func refreshWorkspace() async {
        do {
            let settings = try await client.listSettings()
            if let name = settings.first(where: { $0.key == "platform-name" })?.stringValue, !name.isEmpty {
                workspaceName = name
            }
            if let zone = settings.first(where: { $0.key == "timezone" })?.stringValue, !zone.isEmpty {
                timeZoneIdentifier = zone
            }
            if let week = settings.first(where: { $0.key == "week-start" })?.stringValue, !week.isEmpty {
                weekStart = week
            }
        } catch {
            lastError = error.localizedDescription
        }
    }
}
