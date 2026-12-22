import Foundation

enum Metrics {
    static func habitStreak(checked: Set<String>, today: String) -> Int {
        var cursor = checked.contains(today) ? today : CalendarDay.addDays(today, -1)
        guard checked.contains(cursor) else { return 0 }
        var streak = 0
        while checked.contains(cursor) {
            streak += 1
            cursor = CalendarDay.addDays(cursor, -1)
        }
        return streak
    }

    static func bestStreak(checked: Set<String>) -> Int {
        let days = checked.sorted()
        var best = 0
        var run = 0
        var previous: String?
        for day in days {
            if let previous, CalendarDay.addDays(previous, 1) == day {
                run += 1
            } else {
                run = 1
            }
            previous = day
            best = max(best, run)
        }
        return best
    }

    static func checkRate(checked: Set<String>, days: [String]) -> Double {
        guard !days.isEmpty else { return 0 }
        let hits = days.filter { checked.contains($0) }.count
        return Double(hits) / Double(days.count)
    }

    static func keyResultProgress(current: Double, target: Double) -> Double {
        guard current.isFinite, target.isFinite, target > 0 else { return 0 }
        return min(1, max(0, current / target))
    }

    static func goalProgress(_ results: [KeyResult]) -> Double {
        let counted = results.filter { $0.currentValue.isFinite && $0.targetValue.isFinite && $0.targetValue > 0 }
        guard !counted.isEmpty else { return 0 }
        let total = counted.reduce(0.0) { $0 + keyResultProgress(current: $1.currentValue, target: $1.targetValue) }
        return total / Double(counted.count)
    }

    static func percent(_ value: Double) -> Int {
        Int((value * 100).rounded())
    }

    static func wordCount(_ text: String) -> Int {
        text.split { $0.isWhitespace || $0.isNewline }.count
    }
}
