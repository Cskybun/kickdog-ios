import Foundation

enum CalendarDay {
    static func today(timeZone identifier: String = "UTC") -> String {
        dayKey(Date(), timeZone: identifier)
    }

    static func dayKey(_ date: Date, timeZone identifier: String = "UTC") -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: identifier) ?? TimeZone(secondsFromGMT: 0)!
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 1970, parts.month ?? 1, parts.day ?? 1)
    }

    static func addDays(_ day: String, _ delta: Int) -> String {
        guard let date = utcDate(day) else { return day }
        let next = Calendar(identifier: .gregorian).date(byAdding: .day, value: delta, to: date) ?? date
        return utcDayKey(next)
    }

    static func recentDays(today: String, count: Int) -> [String] {
        (0..<count).map { addDays(today, -((count - 1) - $0)) }
    }

    static func weekdayNarrow(_ day: String) -> String {
        guard let date = utcDate(day) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEEEE"
        return formatter.string(from: date)
    }

    static func weekdayWide(_ day: String) -> String {
        guard let date = utcDate(day) else { return day }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: date)
    }

    static func dayNumber(_ day: String) -> String {
        String(day.suffix(2)).trimmingCharacters(in: CharacterSet(charactersIn: "0"))
    }

    static func formatStamp(_ iso: String) -> String {
        let parser = ISO8601DateFormatter()
        parser.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let fallback = ISO8601DateFormatter()
        let date = parser.date(from: iso) ?? fallback.date(from: iso)
        guard let date else { return iso }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }

    static func weekDays(containing day: String, weekStart: String) -> [String] {
        guard let date = utcDate(day) else { return [day] }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let weekday = calendar.component(.weekday, from: date) // 1 Sunday
        let startOffset: Int
        if weekStart == "sunday" {
            startOffset = weekday - 1
        } else {
            startOffset = (weekday + 5) % 7
        }
        let start = addDays(day, -startOffset)
        return (0..<7).map { addDays(start, $0) }
    }

    static func minutesNow(timeZone identifier: String) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: identifier) ?? .current
        let parts = calendar.dateComponents([.hour, .minute], from: Date())
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    private static func utcDate(_ day: String) -> Date? {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: day)
    }

    private static func utcDayKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
