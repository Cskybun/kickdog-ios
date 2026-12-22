import SwiftUI

struct BundlesView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var bundles: [BundleSummary] = []
    @State private var name = ""
    @State private var summary = ""
    @State private var error: String?

    var body: some View {
        List {
            if let error { ErrorBanner(message: error) }
            Section("New") {
                TextField("Name", text: $name)
                TextField("Summary", text: $summary)
                Button("Add bundle") { Task { await add() } }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Section("Bundles") {
                ForEach(bundles) { bundle in
                    NavigationLink {
                        BundleDetailView(bundleId: bundle.id)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(bundle.name)
                            Text("\(bundle.moduleIds.count) modules · \(bundle.status)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Bundles")
        .kickdogScreen()
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        do { bundles = try await session.client.listBundles() }
        catch { self.error = error.localizedDescription }
    }

    private func add() async {
        do {
            _ = try await session.client.createBundle(name: name, summary: summary)
            name = ""; summary = ""
            await load()
        } catch { self.error = error.localizedDescription }
    }
}

struct BundleDetailView: View {
    @EnvironmentObject private var session: SessionStore
    var bundleId: String
    @State private var bundle: BundleDetail?
    @State private var modules: [CatalogModule] = []
    @State private var error: String?

    var body: some View {
        Form {
            if let error { Text(error).foregroundStyle(.red) }
            if let bundle {
                TextField("Name", text: binding(\.name))
                TextField("Summary", text: binding(\.summary))
                Picker("Status", selection: binding(\.status)) {
                    Text("Draft").tag("draft")
                    Text("Active").tag("active")
                    Text("Parked").tag("parked")
                }
                Section("Modules") {
                    ForEach(bundle.modules) { module in
                        NavigationLink(module.name) { ModuleDetailView(moduleId: module.id) }
                    }
                    ForEach(modules.filter { candidate in !bundle.moduleIds.contains(candidate.id) }) { module in
                        Button("Add \(module.name)") { Task { await add(module) } }
                    }
                }
                Button("Save") { Task { await save() } }
                Button("Delete bundle", role: .destructive) { Task { await remove() } }
            } else {
                ProgressView()
            }
        }
        .navigationTitle(bundle?.name ?? "Bundle")
        .task { await load() }
    }

    private func binding(_ keyPath: WritableKeyPath<BundleDetail, String>) -> Binding<String> {
        Binding(
            get: { bundle?[keyPath: keyPath] ?? "" },
            set: { bundle?[keyPath: keyPath] = $0 }
        )
    }

    private func load() async {
        do {
            bundle = try await session.client.getBundle(id: bundleId)
            modules = try await session.client.listModules()
        } catch { self.error = error.localizedDescription }
    }

    private func save() async {
        guard let bundle else { return }
        do {
            self.bundle = try await session.client.updateBundle(
                id: bundle.id,
                revision: bundle.revision,
                name: bundle.name,
                summary: bundle.summary,
                status: bundle.status,
                moduleIds: bundle.moduleIds
            )
        } catch { self.error = error.localizedDescription }
    }

    private func add(_ module: CatalogModule) async {
        guard var bundle else { return }
        bundle.moduleIds.append(module.id)
        do {
            self.bundle = try await session.client.updateBundle(
                id: bundle.id,
                revision: bundle.revision,
                name: bundle.name,
                summary: bundle.summary,
                status: bundle.status,
                moduleIds: bundle.moduleIds
            )
        } catch { self.error = error.localizedDescription }
    }

    private func remove() async {
        do { try await session.client.deleteBundle(id: bundleId) }
        catch { self.error = error.localizedDescription }
    }
}

struct ModulesView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var modules: [CatalogModule] = []
    @State private var name = ""
    @State private var kind = "skill"
    @State private var error: String?
    private let kinds = ["skill", "mcp", "template", "workflow", "script", "job", "reference"]

    var body: some View {
        List {
            if let error { ErrorBanner(message: error) }
            Section("New") {
                TextField("Name", text: $name)
                Picker("Kind", selection: $kind) {
                    ForEach(kinds, id: \.self) { Text($0).tag($0) }
                }
                Button("Add module") { Task { await add() } }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Section("Modules") {
                ForEach(modules) { module in
                    NavigationLink {
                        ModuleDetailView(moduleId: module.id)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(module.name)
                            Text("\(module.kind) · \(module.status)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Modules")
        .kickdogScreen()
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        do { modules = try await session.client.listModules() }
        catch { self.error = error.localizedDescription }
    }

    private func add() async {
        do {
            _ = try await session.client.createModule(name: name, kind: kind, summary: "")
            name = ""
            await load()
        } catch { self.error = error.localizedDescription }
    }
}

struct ModuleDetailView: View {
    @EnvironmentObject private var session: SessionStore
    var moduleId: String
    @State private var module: CatalogModule?
    @State private var format = "markdown"
    @State private var error: String?

    var body: some View {
        Form {
            if let error { Text(error).foregroundStyle(.red) }
            if module != nil {
                TextField("Name", text: field(\.name))
                TextField("Summary", text: field(\.summary))
                Picker("Kind", selection: field(\.kind)) {
                    ForEach(["skill", "mcp", "template", "workflow", "script", "job", "reference"], id: \.self) { Text($0).tag($0) }
                }
                Picker("Status", selection: field(\.status)) {
                    Text("Draft").tag("draft")
                    Text("Active").tag("active")
                    Text("Parked").tag("parked")
                }
                Picker("Format", selection: $format) {
                    Text("Markdown").tag("markdown")
                    Text("JSON").tag("json")
                    Text("Text").tag("text")
                }
                TextEditor(text: field(\.body)).frame(minHeight: 180)
                Button("Save") { Task { await save() } }
                Button("Delete module", role: .destructive) { Task { await remove() } }
            } else {
                ProgressView()
            }
        }
        .navigationTitle(module?.name ?? "Module")
        .task { await load() }
    }

    private func field(_ keyPath: WritableKeyPath<CatalogModule, String>) -> Binding<String> {
        Binding(
            get: { module?[keyPath: keyPath] ?? "" },
            set: { module?[keyPath: keyPath] = $0 }
        )
    }

    private func load() async {
        do {
            let loaded = try await session.client.getModule(id: moduleId)
            module = loaded
            format = loaded.format
        } catch { self.error = error.localizedDescription }
    }

    private func save() async {
        guard let module else { return }
        do {
            self.module = try await session.client.updateModule(
                id: module.id,
                revision: module.revision,
                name: module.name,
                summary: module.summary,
                body: module.body,
                status: module.status,
                kind: module.kind,
                format: format
            )
        } catch { self.error = error.localizedDescription }
    }

    private func remove() async {
        do { try await session.client.deleteModule(id: moduleId) }
        catch { self.error = error.localizedDescription }
    }
}

struct TablesView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var tables: [KickdogTable] = []
    @State private var name = ""
    @State private var error: String?

    var body: some View {
        List {
            if let error { ErrorBanner(message: error) }
            Section("New") {
                TextField("Table name", text: $name)
                Button("Add table") { Task { await add() } }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Section("Tables") {
                ForEach(tables) { table in
                    NavigationLink(table.name) { TableDetailView(tableId: table.id) }
                }
            }
        }
        .navigationTitle("Tables")
        .kickdogScreen()
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        do { tables = try await session.client.listTables() }
        catch { self.error = error.localizedDescription }
    }

    private func add() async {
        do {
            _ = try await session.client.createTable(name: name)
            name = ""
            await load()
        } catch { self.error = error.localizedDescription }
    }
}

struct TableDetailView: View {
    @EnvironmentObject private var session: SessionStore
    var tableId: String
    @State private var table: KickdogTable?
    @State private var title = ""
    @State private var error: String?

    var body: some View {
        List {
            if let error { ErrorBanner(message: error) }
            if let table {
                Section("Rows") {
                    ForEach(table.rows ?? []) { row in
                        VStack(alignment: .leading) {
                            ForEach(table.columns) { column in
                                HStack {
                                    Text(column.name).foregroundStyle(.secondary)
                                    Spacer()
                                    Text(row.cells[column.id]?.display ?? "")
                                }
                                .font(.subheadline)
                            }
                        }
                    }
                }
                if let first = table.columns.first {
                    Section("Add row") {
                        TextField(first.name, text: $title)
                        Button("Add") { Task { await addRow(columnId: first.id) } }
                    }
                }
                Section {
                    Button("Delete table", role: .destructive) { Task { await remove() } }
                }
            } else {
                ProgressView()
            }
        }
        .navigationTitle(table?.name ?? "Table")
        .task { await load() }
    }

    private func load() async {
        do { table = try await session.client.getTable(id: tableId) }
        catch { self.error = error.localizedDescription }
    }

    private func addRow(columnId: String) async {
        do {
            _ = try await session.client.addTableRow(tableId: tableId, cells: [columnId: title])
            title = ""
            await load()
        } catch { self.error = error.localizedDescription }
    }

    private func remove() async {
        do { try await session.client.deleteTable(id: tableId) }
        catch { self.error = error.localizedDescription }
    }
}
