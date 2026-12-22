import SwiftUI
import UIKit

private enum TodoFilter: String, CaseIterable, Identifiable {
    case all, today, upcoming, done
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

struct TodosView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var todos: [Todo] = []
    @State private var filter: TodoFilter = .all
    @State private var title = ""
    @State private var notes = ""
    @State private var dueOn = ""
    @State private var error: String?
    @State private var editing: Todo?

    var body: some View {
        List {
            if let error { ErrorBanner(message: error) }
            Section {
                TextField("New todo", text: $title)
                TextField("Notes", text: $notes)
                HStack {
                    Button("Today") { dueOn = session.today }
                    Button("Tomorrow") { dueOn = CalendarDay.addDays(session.today, 1) }
                    if !dueOn.isEmpty { Button("Clear") { dueOn = "" } }
                    Spacer()
                    if !dueOn.isEmpty { Text(dueOn).font(.footnote).foregroundStyle(.secondary) }
                }
                .buttonStyle(.bordered)
                Button("Add") { Task { await add() } }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Section {
                Picker("View", selection: $filter) {
                    ForEach(TodoFilter.allCases) { item in
                        Text("\(item.label) \(count(for: item))").tag(item)
                    }
                }
                .pickerStyle(.segmented)
                Text(summary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section {
                ForEach(visible) { todo in
                    todoRow(todo)
                }
            }
        }
        .navigationTitle("Todos")
        .kickdogScreen()
        .refreshable { await load() }
        .task { await load() }
        .sheet(item: $editing) { todo in
            TodoEditor(todo: todo) { updated in
                if let index = todos.firstIndex(where: { $0.id == updated.id }) {
                    todos[index] = updated
                }
            } onDelete: {
                todos.removeAll { $0.id == todo.id }
            }
        }
    }

    private var openTodos: [Todo] { todos.filter { !$0.done && $0.status != "cancelled" } }
    private var overdue: [Todo] { openTodos.filter { ($0.dueOn ?? "9999") < session.today } }
    private var todayItems: [Todo] { openTodos.filter { $0.dueOn == nil || $0.dueOn == session.today } }
    private var upcoming: [Todo] { openTodos.filter { ($0.dueOn ?? "") > session.today } }
    private var doneItems: [Todo] { todos.filter(\.done) }

    private var visible: [Todo] {
        switch filter {
        case .all: return overdue + todayItems.filter { $0.dueOn == session.today || $0.dueOn == nil } + upcoming
        case .today: return overdue + todayItems
        case .upcoming: return upcoming
        case .done: return doneItems
        }
    }

    private var summary: String {
        "\(openTodos.count) open · \(doneItems.count) done · \(overdue.count) overdue"
    }

    private func count(for filter: TodoFilter) -> Int {
        switch filter {
        case .all: return openTodos.count
        case .today: return todayItems.count + overdue.count
        case .upcoming: return upcoming.count
        case .done: return doneItems.count
        }
    }

    @ViewBuilder
    private func todoRow(_ todo: Todo) -> some View {
        let late = !todo.done && (todo.dueOn ?? "9999") < session.today
        HStack(alignment: .top, spacing: 4) {
            CheckButton(done: todo.done, label: todo.done ? "Mark \(todo.title) not done" : "Mark \(todo.title) done") {
                Task { await toggle(todo) }
            }
            Button {
                editing = todo
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(todo.title)
                            .strikethrough(todo.done)
                            .foregroundStyle(todo.done ? Color(.tertiaryLabel) : KickdogTheme.label)
                        if late { StatusBadge(text: "Overdue", tint: KickdogTheme.danger) }
                    }
                    if !todo.notes.isEmpty {
                        Text(todo.notes).font(.footnote).foregroundStyle(.secondary)
                    }
                    if let due = todo.dueOn {
                        Text(due).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
        }
    }

    private func load() async {
        do { todos = try await session.client.listTodos() }
        catch { self.error = error.localizedDescription }
    }

    private func add() async {
        do {
            let created = try await session.client.createTodo(
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes,
                dueOn: dueOn.isEmpty ? nil : dueOn
            )
            todos.insert(created, at: 0)
            title = ""; notes = ""; dueOn = ""
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func toggle(_ todo: Todo) async {
        do {
            let updated = try await session.client.updateTodo(id: todo.id, done: !todo.done)
            if let index = todos.firstIndex(where: { $0.id == todo.id }) { todos[index] = updated }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct TodoEditor: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss
    @State var todo: Todo
    var onSave: (Todo) -> Void
    var onDelete: () -> Void
    @State private var dueEnabled = false
    @State private var dueDate = Date()
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $todo.title)
                TextField("Notes", text: $todo.notes, axis: .vertical)
                Toggle("Due date", isOn: $dueEnabled)
                if dueEnabled {
                    DatePicker("Due", selection: $dueDate, displayedComponents: .date)
                }
                if let error { Text(error).foregroundStyle(.red) }
                Button("Delete", role: .destructive) {
                    Task { await remove() }
                }
            }
            .navigationTitle("Todo")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { Task { await save() } } }
            }
            .onAppear {
                dueEnabled = todo.dueOn != nil
                if let due = todo.dueOn {
                    let formatter = DateFormatter()
                    formatter.calendar = Calendar(identifier: .gregorian)
                    formatter.locale = Locale(identifier: "en_US_POSIX")
                    formatter.timeZone = TimeZone(secondsFromGMT: 0)
                    formatter.dateFormat = "yyyy-MM-dd"
                    dueDate = formatter.date(from: due) ?? Date()
                }
            }
        }
    }

    private func save() async {
        do {
            let due: String?? = dueEnabled ? .some(CalendarDay.dayKey(dueDate, timeZone: "UTC")) : .some(nil)
            let updated = try await session.client.updateTodo(id: todo.id, title: todo.title, notes: todo.notes, dueOn: due)
            onSave(updated)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func remove() async {
        do {
            try await session.client.deleteTodo(id: todo.id)
            onDelete()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
