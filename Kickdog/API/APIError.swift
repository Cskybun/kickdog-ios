import Foundation

struct APIError: LocalizedError, Equatable {
    var status: Int
    var code: String
    var message: String

    var errorDescription: String? { message }

    static func from(status: Int, data: Data) -> APIError {
        if let body = try? JSONDecoder().decode(APIErrorBody.self, from: data) {
            return APIError(status: status, code: body.error.code, message: body.error.message)
        }
        let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if text.hasPrefix("<") || text.lowercased().contains("<html") {
            return APIError(status: status, code: "http", message: "The API URL did not return Kickdog JSON (\(status)).")
        }
        return APIError(status: status, code: "http", message: text.isEmpty ? "Request failed (\(status))" : text)
    }
}
