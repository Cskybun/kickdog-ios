import SwiftUI

struct GoalsView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var goals: [Objective] = []
    @State private var title = ""
    @State private var period = ""
    @State private var description = ""
    @State private var error: String?

    var body: some View {
        List {
            if let error { ErrorBanner(message: error) }
            if !goals.isEmpty {
                Section {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Overall progress").font(.headline)
                            Text("\(active.count) active · \(done.count) done · \(Metrics.percent(overall))% across active goals")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(Metrics.percent(overall))%")
                    }
                    ProgressView(value: overall)
                }
            }
            Section("New") {
                TextField("Objective", text: $title)
                TextField("Period", text: $period)
                TextField("Description", text: $description)
                Button("Add objective") { Task { await add() } }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            ForEach(goals) { goal in
                Section(goal.title) {
                    GoalCard(goal: goal) { await load() }
                }
            }
        }
        .navigationTitle("Goals")
        .kickdogScreen()
        .refreshable { await load() }
        .task { await load() }
    }

    private var active: [Objective] { goals.filter { $0.status == "active" } }
    private var done: [Objective] { goals.filter { $0.status == "completed" } }
    private var overall: Double {
        guard !active.isEmpty else { return 0 }
        return active.reduce(0) { $0 + Metrics.goalProgress($1.keyResults) } / Double(active.count)
    }

    private func load() async {
        do { goals = try await session.client.listObjectives() }
        catch { self.error = error.localizedDescription }
    }

    private func add() async {
        do {
            _ = try await session.client.createObjective(title: title, description: description, period: period)
            title = ""; period = ""; description = ""
            await load()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct GoalCard: View {
    @EnvironmentObject private var session: SessionStore
    @State var goal: Objective
    var onChange: () async -> Void
    @State private var krTitle = ""
    @State private var krTarget = "1"
    @State private var krUnit = ""
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Title", text: $goal.title)
            TextField("Period", text: $goal.period)
            TextField("Description", text: $goal.description)
            ProgressView(value: Metrics.goalProgress(goal.keyResults))
            Text("\(goal.keyResults.count) key results · \(Metrics.percent(Metrics.goalProgress(goal.keyResults)))%")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Picker("Status", selection: $goal.status) {
                Text("Active").tag("active")
                Text("Done").tag("completed")
                Text("Dropped").tag("dropped")
            }
            Button("Save objective") { Task { await save() } }
            ForEach($goal.keyResults) { $result in
                VStack(alignment: .leading) {
                    TextField("Key result", text: $result.title)
                    HStack {
                        TextField("Current", value: $result.currentValue, format: .number)
                        TextField("Target", value: $result.targetValue, format: .number)
                        TextField("Unit", text: $result.unit)
                    }
                    ProgressView(value: Metrics.keyResultProgress(current: result.currentValue, target: result.targetValue))
                    HStack {
                        Button("Save") { Task { await saveResult(result) } }
                        Button("Delete", role: .destructive) { Task { await deleteResult(result) } }
                    }
                    .font(.footnote)
                }
            }
            TextField("New key result", text: $krTitle)
            HStack {
                TextField("Target", text: $krTarget).keyboardType(.decimalPad)
                TextField("Unit", text: $krUnit)
            }
            Button("Add key result") { Task { await addResult() } }
            Button("Delete objective", role: .destructive) { Task { await remove() } }
            if let error { Text(error).font(.footnote).foregroundStyle(.red) }
        }
    }

    private func save() async {
        do {
            _ = try await session.client.updateObjective(id: goal.id, title: goal.title, description: goal.description, period: goal.period, status: goal.status)
            await onChange()
        } catch { self.error = error.localizedDescription }
    }

    private func saveResult(_ result: KeyResult) async {
        do {
            _ = try await session.client.updateKeyResult(objectiveId: goal.id, id: result.id, title: result.title, current: result.currentValue, target: result.targetValue, unit: result.unit)
            await onChange()
        } catch { self.error = error.localizedDescription }
    }

    private func deleteResult(_ result: KeyResult) async {
        do {
            try await session.client.deleteKeyResult(objectiveId: goal.id, id: result.id)
            await onChange()
        } catch { self.error = error.localizedDescription }
    }

    private func addResult() async {
        do {
            _ = try await session.client.createKeyResult(objectiveId: goal.id, title: krTitle, current: 0, target: Double(krTarget) ?? 1, unit: krUnit)
            krTitle = ""; krTarget = "1"; krUnit = ""
            await onChange()
        } catch { self.error = error.localizedDescription }
    }

    private func remove() async {
        do {
            try await session.client.deleteObjective(id: goal.id)
            await onChange()
        } catch { self.error = error.localizedDescription }
    }
}
