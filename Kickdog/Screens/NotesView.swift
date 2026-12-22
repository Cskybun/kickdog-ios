import SwiftUI

private enum NoteSort: String, CaseIterable, Identifiable {
    case newest, oldest, title
    var id: String { rawValue }
    var label: String {
        switch self {
        case .newest: return "Newest"
        case .oldest: return "Oldest"
        case .title: return "Title"
        }
    }
}

struct NotesView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var notes: [Note] = []
    @State private var query = ""
    @State private var sort: NoteSort = .newest
    @State private var selected: Note?
    @State private var error: String?

    var body: some View {
        List {
            if let error { ErrorBanner(message: error) }
            Section {
                TextField("Search notes", text: $query)
                Picker("Sort", selection: $sort) {
                    ForEach(NoteSort.allCases) { item in Text(item.label).tag(item) }
                }
            }
            Section {
                ForEach(visible) { note in
                    Button {
                        selected = note
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(note.title).font(.headline).foregroundStyle(KickdogTheme.label)
                            Text("\(Metrics.wordCount(note.body)) words · \(CalendarDay.formatStamp(note.updatedAt))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Notes")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    selected = Note(id: "", title: "", body: "", createdAt: "", updatedAt: "")
                } label: { Image(systemName: "plus") }
            }
        }
        .kickdogScreen()
        .refreshable { await load() }
        .task { await load() }
        .sheet(item: $selected) { note in
            NoteEditor(note: note) { await load() }
        }
    }

    private var visible: [Note] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches = needle.isEmpty ? notes : notes.filter {
            $0.title.lowercased().contains(needle) || $0.body.lowercased().contains(needle)
        }
        return matches.sorted { lhs, rhs in
            switch sort {
            case .title: return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
            case .oldest: return lhs.updatedAt < rhs.updatedAt
            case .newest: return lhs.updatedAt > rhs.updatedAt
            }
        }
    }

    private func load() async {
        do { notes = try await session.client.listNotes() }
        catch { self.error = error.localizedDescription }
    }
}

struct NoteEditor: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss
    @State var note: Note
    var onChange: () async -> Void
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $note.title)
                TextEditor(text: $note.body).frame(minHeight: 240)
                Text("\(Metrics.wordCount(note.body)) words")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if let error { Text(error).foregroundStyle(.red) }
                if !note.id.isEmpty {
                    Button("Delete", role: .destructive) { Task { await remove() } }
                }
            }
            .navigationTitle(note.id.isEmpty ? "New note" : "Note")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { Task { await save() } } }
            }
        }
    }

    private func save() async {
        do {
            if note.id.isEmpty {
                _ = try await session.client.createNote(title: note.title, body: note.body)
            } else {
                _ = try await session.client.updateNote(id: note.id, title: note.title, body: note.body)
            }
            await onChange()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func remove() async {
        do {
            try await session.client.deleteNote(id: note.id)
            await onChange()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
