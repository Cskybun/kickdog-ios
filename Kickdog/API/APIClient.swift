import Foundation

final class APIClient {
    var baseURL: URL
    var token: String?

    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init(baseURL: URL, token: String? = nil, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.token = token
        self.session = session
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        self.decoder = decoder
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        self.encoder = encoder
    }

    func health() async throws -> HealthStatus {
        try await send("GET", "/health", authorized: false)
    }

    func register(email: String, password: String, displayName: String?) async throws -> AuthSession {
        var body: [String: Any] = ["email": email, "password": password]
        if let displayName, !displayName.isEmpty { body["display_name"] = displayName }
        return try await send("POST", "/api/auth/register", body: body, authorized: false)
    }

    func login(email: String, password: String) async throws -> AuthSession {
        try await send("POST", "/api/auth/login", body: ["email": email, "password": password], authorized: false)
    }

    func logout() async throws {
        try await sendEmpty("POST", "/api/auth/logout")
    }

    func me() async throws -> Account {
        try await send("GET", "/api/auth/me")
    }

    func listTodos() async throws -> [Todo] {
        try await send("GET", "/api/todos?limit=500")
    }

    func createTodo(title: String, notes: String, dueOn: String?) async throws -> Todo {
        var body: [String: Any] = ["title": title, "notes": notes]
        if let dueOn { body["due_on"] = dueOn }
        return try await send("POST", "/api/todos", body: body)
    }

    func updateTodo(id: String, title: String? = nil, notes: String? = nil, done: Bool? = nil, dueOn: String?? = nil) async throws -> Todo {
        var body: [String: Any] = [:]
        if let title { body["title"] = title }
        if let notes { body["notes"] = notes }
        if let done { body["status"] = done ? "done" : "open" }
        if let dueOn { body["due_on"] = dueOn ?? NSNull() }
        return try await send("PATCH", "/api/todos/\(id)", body: body)
    }

    func deleteTodo(id: String) async throws {
        try await sendEmpty("DELETE", "/api/todos/\(id)")
    }

    func listPlannerEvents(from: String? = nil, to: String? = nil) async throws -> [PlannerEvent] {
        var parts = ["limit=500"]
        if let from { parts.append("from=\(from)") }
        if let to { parts.append("to=\(to)") }
        return try await send("GET", "/api/planner/events?\(parts.joined(separator: "&"))")
    }

    func createPlannerEvent(day: String, startsMinute: Int, endsMinute: Int, title: String, notes: String, category: PlannerCategory) async throws -> PlannerEvent {
        try await send("POST", "/api/planner/events", body: [
            "day": day,
            "starts_minute": startsMinute,
            "ends_minute": endsMinute,
            "title": title,
            "notes": notes,
            "category": category.rawValue
        ])
    }

    func updatePlannerEvent(id: String, day: String, startsMinute: Int, endsMinute: Int, title: String, notes: String, category: PlannerCategory) async throws -> PlannerEvent {
        try await send("PATCH", "/api/planner/events/\(id)", body: [
            "day": day,
            "starts_minute": startsMinute,
            "ends_minute": endsMinute,
            "title": title,
            "notes": notes,
            "category": category.rawValue
        ])
    }

    func deletePlannerEvent(id: String) async throws {
        try await sendEmpty("DELETE", "/api/planner/events/\(id)")
    }

    func listHabits() async throws -> [Habit] {
        try await send("GET", "/api/habits?limit=500")
    }

    func createHabit(name: String) async throws -> Habit {
        try await send("POST", "/api/habits", body: ["name": name])
    }

    func deleteHabit(id: String) async throws {
        try await sendEmpty("DELETE", "/api/habits/\(id)")
    }

    func listHabitLogs(habitId: String) async throws -> [HabitLog] {
        try await send("GET", "/api/habits/\(habitId)/logs?limit=500")
    }

    func logHabit(habitId: String, day: String) async throws -> HabitLog {
        try await send("POST", "/api/habits/\(habitId)/logs", body: ["occurred_on": day])
    }

    func deleteHabitLog(habitId: String, logId: String) async throws {
        try await sendEmpty("DELETE", "/api/habits/\(habitId)/logs/\(logId)")
    }

    func listObjectives() async throws -> [Objective] {
        try await send("GET", "/api/objectives?limit=500")
    }

    func createObjective(title: String, description: String, period: String) async throws -> Objective {
        try await send("POST", "/api/objectives", body: [
            "title": title,
            "description": description,
            "period": period
        ])
    }

    func updateObjective(id: String, title: String? = nil, description: String? = nil, period: String? = nil, status: String? = nil) async throws -> Objective {
        var body: [String: Any] = [:]
        if let title { body["title"] = title }
        if let description { body["description"] = description }
        if let period { body["period"] = period }
        if let status { body["status"] = status }
        return try await send("PATCH", "/api/objectives/\(id)", body: body)
    }

    func deleteObjective(id: String) async throws {
        try await sendEmpty("DELETE", "/api/objectives/\(id)")
    }

    func createKeyResult(objectiveId: String, title: String, current: Double, target: Double, unit: String) async throws -> KeyResult {
        try await send("POST", "/api/objectives/\(objectiveId)/key-results", body: [
            "title": title,
            "current_value": current,
            "target_value": target,
            "unit": unit
        ])
    }

    func updateKeyResult(objectiveId: String, id: String, title: String? = nil, current: Double? = nil, target: Double? = nil, unit: String? = nil) async throws -> KeyResult {
        var body: [String: Any] = [:]
        if let title { body["title"] = title }
        if let current { body["current_value"] = current }
        if let target { body["target_value"] = target }
        if let unit { body["unit"] = unit }
        return try await send("PATCH", "/api/objectives/\(objectiveId)/key-results/\(id)", body: body)
    }

    func deleteKeyResult(objectiveId: String, id: String) async throws {
        try await sendEmpty("DELETE", "/api/objectives/\(objectiveId)/key-results/\(id)")
    }

    func listNotes() async throws -> [Note] {
        try await send("GET", "/api/documents?limit=500")
    }

    func createNote(title: String, body: String) async throws -> Note {
        try await send("POST", "/api/documents", body: ["title": title, "body": body])
    }

    func updateNote(id: String, title: String, body: String) async throws -> Note {
        try await send("PATCH", "/api/documents/\(id)", body: ["title": title, "body": body])
    }

    func deleteNote(id: String) async throws {
        try await sendEmpty("DELETE", "/api/documents/\(id)")
    }

    func listWikiPages() async throws -> [WikiPage] {
        try await send("GET", "/api/wiki/pages?limit=500")
    }

    func getWikiPage(id: String) async throws -> WikiPage {
        try await send("GET", "/api/wiki/pages/\(id)")
    }

    func createWikiPage(title: String) async throws -> WikiPage {
        try await send("POST", "/api/wiki/pages", body: ["title": title])
    }

    func updateWikiPage(id: String, title: String? = nil, body: String? = nil, outline: [OutlineNode]? = nil) async throws -> WikiPage {
        var payload: [String: Any] = [:]
        if let title { payload["title"] = title }
        if let body { payload["body"] = body }
        if let outline {
            payload["outline"] = outline.map(Self.outlineJSON)
        }
        return try await send("PATCH", "/api/wiki/pages/\(id)", body: payload)
    }

    func deleteWikiPage(id: String) async throws {
        try await sendEmpty("DELETE", "/api/wiki/pages/\(id)")
    }

    func listModules() async throws -> [CatalogModule] {
        try await send("GET", "/api/modules?limit=500")
    }

    func getModule(id: String) async throws -> CatalogModule {
        try await send("GET", "/api/modules/\(id)")
    }

    func createModule(name: String, kind: String, summary: String) async throws -> CatalogModule {
        try await send("POST", "/api/modules", body: [
            "name": name,
            "kind": kind,
            "summary": summary
        ])
    }

    func updateModule(id: String, revision: Int, name: String, summary: String, body: String, status: String, kind: String, format: String) async throws -> CatalogModule {
        try await send("PATCH", "/api/modules/\(id)", body: [
            "revision": revision,
            "name": name,
            "summary": summary,
            "body": body,
            "status": status,
            "kind": kind,
            "config": ["format": format]
        ])
    }

    func deleteModule(id: String) async throws {
        try await sendEmpty("DELETE", "/api/modules/\(id)")
    }

    func listBundles() async throws -> [BundleSummary] {
        try await send("GET", "/api/bundles?limit=500")
    }

    func getBundle(id: String) async throws -> BundleDetail {
        try await send("GET", "/api/bundles/\(id)")
    }

    func createBundle(name: String, summary: String) async throws -> BundleDetail {
        try await send("POST", "/api/bundles", body: ["name": name, "summary": summary])
    }

    func updateBundle(id: String, revision: Int, name: String, summary: String, status: String, moduleIds: [String]) async throws -> BundleDetail {
        try await send("PATCH", "/api/bundles/\(id)", body: [
            "revision": revision,
            "name": name,
            "summary": summary,
            "status": status,
            "module_ids": moduleIds
        ])
    }

    func deleteBundle(id: String) async throws {
        try await sendEmpty("DELETE", "/api/bundles/\(id)")
    }

    func listSettings() async throws -> [Setting] {
        try await send("GET", "/api/settings?limit=500")
    }

    func updateSetting(key: String, revision: Int, value: String) async throws -> Setting {
        try await send("PATCH", "/api/settings/\(key)", body: [
            "revision": revision,
            "value": value
        ])
    }

    func listTables() async throws -> [KickdogTable] {
        try await send("GET", "/api/tables?limit=500")
    }

    func getTable(id: String) async throws -> KickdogTable {
        try await send("GET", "/api/tables/\(id)")
    }

    func createTable(name: String) async throws -> KickdogTable {
        try await send("POST", "/api/tables", body: [
            "name": name,
            "columns": [["name": "Title", "kind": "text"]]
        ])
    }

    func addTableRow(tableId: String, cells: [String: Any]) async throws -> TableRow {
        try await send("POST", "/api/tables/\(tableId)/rows", body: ["cells": cells])
    }

    func deleteTable(id: String) async throws {
        try await sendEmpty("DELETE", "/api/tables/\(id)")
    }

    private static func outlineJSON(_ node: OutlineNode) -> [String: Any] {
        [
            "id": node.id,
            "text": node.text,
            "note": node.note,
            "collapsed": node.collapsed,
            "children": node.children.map(outlineJSON)
        ]
    }

    private func send<T: Decodable>(_ method: String, _ path: String, body: [String: Any]? = nil, authorized: Bool = true) async throws -> T {
        let data = try await perform(method, path, body: body, authorized: authorized)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError(status: 0, code: "decode", message: "Could not read the server response.")
        }
    }

    private func sendEmpty(_ method: String, _ path: String) async throws {
        _ = try await perform(method, path, body: nil, authorized: true)
    }

    private func perform(_ method: String, _ path: String, body: [String: Any]?, authorized: Bool) async throws -> Data {
        guard let url = URL(string: path, relativeTo: baseURL)?.absoluteURL else {
            throw APIError(status: 0, code: "invalid", message: "The API URL is not valid.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 20
        if authorized, let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 204 { return Data() }
        guard (200..<300).contains(status) else {
            throw APIError.from(status: status, data: data)
        }
        if let contentType = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Type"),
           !contentType.contains("json"),
           !data.isEmpty {
            throw APIError(status: status, code: "unavailable", message: "The API URL did not return Kickdog JSON. Check the server address.")
        }
        return data
    }
}
