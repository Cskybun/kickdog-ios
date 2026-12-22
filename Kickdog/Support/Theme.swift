import SwiftUI

enum KickdogTheme {
    static let background = Color(.systemGroupedBackground)
    static let card = Color(.secondarySystemGroupedBackground)
    static let label = Color(.label)
    static let secondaryLabel = Color(.secondaryLabel)
    static let separator = Color(.separator)
    static let accent = Color(.systemBlue)
    static let danger = Color(.systemRed)
    static let success = Color(.systemGreen)
    static let cardRadius: CGFloat = 14
    static let controlRadius: CGFloat = 10
    static let fieldRadius: CGFloat = 12
}

enum PlannerCategory: String, CaseIterable, Codable, Identifiable {
    case focus, work, personal, health, errand, rest

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .focus: Color(.systemBlue)
        case .work: Color(.systemIndigo)
        case .personal: Color(.systemPink)
        case .health: Color(.systemGreen)
        case .errand: Color(.systemOrange)
        case .rest: Color(.systemTeal)
        }
    }

    var label: String { rawValue.capitalized }
}
