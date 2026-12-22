import SwiftUI

struct ErrorBanner: View {
    var message: String

    var body: some View {
        Text(message)
            .font(.footnote)
            .foregroundStyle(KickdogTheme.danger)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
    }
}

struct CheckButton: View {
    var done: Bool
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(done ? KickdogTheme.accent : KickdogTheme.secondaryLabel)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(done ? .isSelected : [])
    }
}

struct StatusBadge: View {
    var text: String
    var tint: Color

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(tint.opacity(0.14), in: Capsule())
            .foregroundStyle(tint)
    }
}

struct EmptyRow: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(KickdogTheme.secondaryLabel)
    }
}

extension View {
    func kickdogScreen() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(KickdogTheme.background)
    }
}
