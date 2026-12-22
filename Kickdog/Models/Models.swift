import Foundation

struct APIErrorBody: Decodable {
    struct Inner: Decodable {
        var code: String
        var message: String
    }
    var error: Inner
}

struct HealthStatus: Decodable {
    var status: String
}

struct Account: Codable, Equatable, Identifiable {
    var id: String
    var email: String
    var displayName: String
    var createdAt: String
}

struct AuthSession: Decodable {
    var token: String
    var expiresAt: String
    var user: Account
}

struct Todo: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var notes: String
    var status: String
    var dueOn: String?
    var createdAt: String
    var updatedAt: String

    var done: Bool { status == "done" }
}

struct PlannerEvent: Codable, Equatable, Identifiable {
    var id: String
    var day: String
    var startsMinute: Int
    var endsMinute: Int
    var title: String
    var notes: String
    var category: PlannerCategory
    var createdAt: String
    var updatedAt: String
}

struct Habit: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var description: String
    var cadence: String
    var createdAt: String
    var updatedAt: String
}

struct HabitLog: Codable, Equatable, Identifiable {
    var id: String
    var habitId: String
    var occurredOn: String
    var note: String
    var createdAt: String
}

struct KeyResult: Codable, Equatable, Identifiable {
    var id: String
    var objectiveId: String
    var title: String
    var targetValue: Double
    var currentValue: Double
    var unit: String
    var createdAt: String
    var updatedAt: String
}

struct Objective: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var description: String
    var period: String
    var status: String
    var keyResults: [KeyResult]
    var createdAt: String
    var updatedAt: String
}

struct Note: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var body: String
    var createdAt: String
    var updatedAt: String
}

struct WikiPageSummary: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var slug: String
    var parentId: String?
    var position: Int
    var createdAt: String
    var updatedAt: String
}

struct OutlineNode: Codable, Equatable, Identifiable {
    var id: String
    var text: String
    var note: String
    var collapsed: Bool
    var children: [OutlineNode]
}

struct WikiPage: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var slug: String
    var parentId: String?
    var position: Int
    var body: String
    var outline: [OutlineNode]
    var createdAt: String
    var updatedAt: String
}

struct WikiTreeNode: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var slug: String
    var position: Int
    var children: [WikiTreeNode]
}

struct WikiTree: Decodable {
    var roots: [WikiTreeNode]
}

struct CatalogModule: Codable, Equatable, Identifiable {
    var id: String
    var slug: String
    var name: String
    var kind: String
    var summary: String
    var body: String
    var status: String
    var config: [String: JSONValue]
    var revision: Int
    var createdAt: String
    var updatedAt: String

    var format: String {
        if case let .string(value) = config["format"] { return value }
        return "markdown"
    }
}

struct BundleSummary: Codable, Equatable, Identifiable {
    var id: String
    var slug: String
    var name: String
    var summary: String
    var status: String
    var moduleIds: [String]
    var revision: Int
    var createdAt: String
    var updatedAt: String
}

struct BundleDetail: Codable, Equatable, Identifiable {
    var id: String
    var slug: String
    var name: String
    var summary: String
    var status: String
    var moduleIds: [String]
    var modules: [CatalogModule]
    var revision: Int
    var createdAt: String
    var updatedAt: String
}

struct Setting: Codable, Equatable, Identifiable {
    var key: String
    var value: JSONValue
    var valueType: String
    var description: String
    var builtin: Bool
    var stored: Bool
    var defaultValue: JSONValue?
    var revision: Int
    var createdAt: String?
    var updatedAt: String?

    var id: String { key }

    var stringValue: String {
        if case let .string(text) = value { return text }
        return ""
    }
}

struct TableColumn: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var kind: String
    var position: Int
}

struct TableRow: Codable, Equatable, Identifiable {
    var id: String
    var position: Int
    var cells: [String: JSONValue]
    var createdAt: String
    var updatedAt: String
}

struct KickdogTable: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var description: String
    var columns: [TableColumn]
    var rows: [TableRow]?
    var createdAt: String
    var updatedAt: String
}

enum JSONValue: Codable, Equatable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case object([String: JSONValue])
    case array([JSONValue])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([String: JSONValue].self) {
            self = .object(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON")
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .bool(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .null: try container.encodeNil()
        }
    }

    var display: String {
        switch self {
        case .string(let value): return value
        case .number(let value):
            if value.rounded() == value { return String(Int(value)) }
            return String(value)
        case .bool(let value): return value ? "Yes" : "No"
        case .object, .array:
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            if let data = try? encoder.encode(self), let text = String(data: data, encoding: .utf8) {
                return text
            }
            return ""
        case .null: return ""
        }
    }
}
