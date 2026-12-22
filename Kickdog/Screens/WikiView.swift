import SwiftUI

struct WikiView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var pages: [WikiPage] = []
    @State private var title = ""
    @State private var error: String?

    var body: some View {
        List {
            if let error { ErrorBanner(message: error) }
            Section("Pages") {
                ForEach(pages) { page in
                    NavigationLink(page.title) {
                        WikiPageView(pageId: page.id)
                    }
                }
                HStack {
                    TextField("New page", text: $title)
                    Button("Add") { Task { await add() } }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .navigationTitle("Wiki")
        .kickdogScreen()
        .refreshable { await load() }
        .task { await load() }
    }

    private func load() async {
        do { pages = try await session.client.listWikiPages() }
        catch { self.error = error.localizedDescription }
    }

    private func add() async {
        do {
            _ = try await session.client.createWikiPage(title: title.trimmingCharacters(in: .whitespacesAndNewlines))
            title = ""
            await load()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct WikiPageView: View {
    @EnvironmentObject private var session: SessionStore
    var pageId: String
    @State private var page: WikiPage?
    @State private var bullet = ""
    @State private var error: String?

    var body: some View {
        Form {
            if let error { Text(error).foregroundStyle(.red) }
            if let page {
                Section("Page") {
                    TextField("Title", text: Binding(
                        get: { self.page?.title ?? "" },
                        set: { self.page?.title = $0 }
                    ))
                    TextEditor(text: Binding(
                        get: { self.page?.body ?? "" },
                        set: { self.page?.body = $0 }
                    ))
                    .frame(minHeight: 120)
                    Button("Save page") { Task { await save() } }
                }
                Section("Outline") {
                    OutlineList(nodes: page.outline)
                    HStack {
                        TextField("New bullet", text: $bullet)
                        Button("Add") { Task { await addBullet() } }
                    }
                }
                Section {
                    Button("Delete page", role: .destructive) { Task { await remove() } }
                }
            } else {
                ProgressView()
            }
        }
        .navigationTitle(page?.title ?? "Wiki")
        .task { await load() }
    }

    private func load() async {
        do { page = try await session.client.getWikiPage(id: pageId) }
        catch { self.error = error.localizedDescription }
    }

    private func save() async {
        guard let page else { return }
        do {
            self.page = try await session.client.updateWikiPage(id: page.id, title: page.title, body: page.body, outline: page.outline)
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func addBullet() async {
        guard var page else { return }
        let node = OutlineNode(id: UUID().uuidString.lowercased(), text: bullet, note: "", collapsed: false, children: [])
        page.outline.append(node)
        do {
            self.page = try await session.client.updateWikiPage(id: page.id, outline: page.outline)
            bullet = ""
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func remove() async {
        do { try await session.client.deleteWikiPage(id: pageId) }
        catch { self.error = error.localizedDescription }
    }
}

struct OutlineList: View {
    var nodes: [OutlineNode]
    var depth: Int = 0

    var body: some View {
        ForEach(nodes) { node in
            VStack(alignment: .leading, spacing: 2) {
                Text(node.text)
                    .padding(.leading, CGFloat(depth) * 16)
                if !node.note.isEmpty {
                    Text(node.note).font(.footnote).foregroundStyle(.secondary)
                        .padding(.leading, CGFloat(depth) * 16)
                }
            }
            if !node.children.isEmpty {
                OutlineList(nodes: node.children, depth: depth + 1)
            }
        }
    }
}
