import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var plannerToday = 0
    @State private var wiki = 0
    @State private var todosOpen = 0
    @State private var notes = 0
    @State private var habits = 0
    @State private var goalsActive = 0
    @State private var overdue = 0
    @State private var bundles = 0
    @State private var modules = 0
    @State private var error: String?

    var body: some View {
        List {
            Section {
                Text("Plan the day, then keep todos, notes, habits, and goals in one calm place.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            }
            if let error { ErrorBanner(message: error) }
            Section("Apps") {
                NavigationLink { PlannerView() } label: {
                    homeRow("Planner", systemImage: "calendar", subtitle: plannerToday == 1 ? "1 block today" : "\(plannerToday) blocks today")
                }
                NavigationLink { WikiView() } label: {
                    homeRow("Wiki", systemImage: "book.closed", subtitle: wiki == 1 ? "1 page" : "\(wiki) pages")
                }
                NavigationLink { TodosView() } label: {
                    HStack {
                        homeRow("Todos", systemImage: "checkmark.circle", subtitle: "\(todosOpen) open")
                        if overdue > 0 { StatusBadge(text: "\(overdue) overdue", tint: KickdogTheme.danger) }
                    }
                }
                NavigationLink { NotesView() } label: {
                    homeRow("Notes", systemImage: "note.text", subtitle: notes == 1 ? "1 note" : "\(notes) notes")
                }
                NavigationLink { HabitsView() } label: {
                    homeRow("Habits", systemImage: "flame", subtitle: habits == 1 ? "1 habit" : "\(habits) habits")
                }
                NavigationLink { GoalsView() } label: {
                    homeRow("Goals", systemImage: "target", subtitle: "\(goalsActive) active")
                }
                NavigationLink { BundlesView() } label: {
                    homeRow("Bundles", systemImage: "square.stack.3d.up", subtitle: "\(bundles) bundles · \(modules) modules")
                }
                NavigationLink { SettingsView() } label: {
                    homeRow("Settings", systemImage: "gearshape", subtitle: "Workspace defaults")
                }
            }
        }
        .navigationTitle(session.workspaceName)
        .kickdogScreen()
        .refreshable { await load() }
        .task { await load() }
    }

    private func homeRow(_ title: String, systemImage: String, subtitle: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(subtitle).font(.footnote).foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: systemImage)
        }
    }

    private func load() async {
        error = nil
        do {
            async let todos = session.client.listTodos()
            async let events = session.client.listPlannerEvents(from: session.today, to: session.today)
            async let pages = session.client.listWikiPages()
            async let noteList = session.client.listNotes()
            async let habitList = session.client.listHabits()
            async let goals = session.client.listObjectives()
            async let bundleList = session.client.listBundles()
            async let moduleList = session.client.listModules()
            let loadedTodos = try await todos
            todosOpen = loadedTodos.filter { !$0.done && $0.status != "cancelled" }.count
            overdue = loadedTodos.filter { !$0.done && ($0.dueOn ?? "9999") < session.today }.count
            plannerToday = try await events.count
            wiki = try await pages.count
            notes = try await noteList.count
            habits = try await habitList.count
            goalsActive = try await goals.filter { $0.status == "active" }.count
            bundles = try await bundleList.count
            modules = try await moduleList.count
        } catch {
            self.error = error.localizedDescription
        }
    }
}
