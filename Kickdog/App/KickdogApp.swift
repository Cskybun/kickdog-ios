import SwiftUI

@main
struct KickdogApp: App {
    @StateObject private var session = SessionStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(session)
                .tint(KickdogTheme.accent)
        }
    }
}
