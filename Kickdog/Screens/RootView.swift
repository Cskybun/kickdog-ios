import SwiftUI

struct RootView: View {
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        Group {
            if session.bootstrapping {
                ProgressView("Loading Kickdog")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(KickdogTheme.background)
            } else if session.user == nil {
                LoginView()
            } else {
                MainTabView()
            }
        }
        .task { await session.bootstrap() }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house") }
            NavigationStack { PlannerView() }
                .tabItem { Label("Planner", systemImage: "calendar") }
            NavigationStack { TodosView() }
                .tabItem { Label("Todos", systemImage: "checkmark.circle") }
            NavigationStack { HabitsView() }
                .tabItem { Label("Habits", systemImage: "flame") }
            NavigationStack { MoreView() }
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
    }
}

struct MoreView: View {
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        List {
            Section("Apps") {
                NavigationLink { NotesView() } label: { Label("Notes", systemImage: "note.text") }
                NavigationLink { GoalsView() } label: { Label("Goals", systemImage: "target") }
                NavigationLink { WikiView() } label: { Label("Wiki", systemImage: "book.closed") }
                NavigationLink { BundlesView() } label: { Label("Bundles", systemImage: "square.stack.3d.up") }
                NavigationLink { ModulesView() } label: { Label("Modules", systemImage: "shippingbox") }
                NavigationLink { TablesView() } label: { Label("Tables", systemImage: "tablecells") }
                NavigationLink { SettingsView() } label: { Label("Settings", systemImage: "gearshape") }
            }
            if let user = session.user {
                Section("Account") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(user.displayName).font(.headline)
                        Text(user.email).font(.footnote).foregroundStyle(.secondary)
                    }
                    Button("Sign out", role: .destructive) {
                        Task { await session.signOut() }
                    }
                }
            }
        }
        .navigationTitle("More")
        .kickdogScreen()
    }
}
