import Foundation

struct TimelineEvent: Equatable {
    var id: String
    var startsMinute: Int
    var endsMinute: Int
}

struct PositionedBlock<T: Equatable>: Equatable where T: Identifiable, T.ID == String {
    var event: T
    var lane: Int
    var lanes: Int
    var topPct: Double
    var heightPct: Double
}

enum PlannerTime {
    static func parse(_ value: String) -> Int? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: ":")
        guard parts.count == 2, let hours = Int(parts[0]), let minutes = Int(parts[1]) else { return nil }
        guard hours >= 0, hours <= 24, minutes >= 0, minutes <= 59 else { return nil }
        let total = hours * 60 + minutes
        guard total >= 0, total <= 1440 else { return nil }
        return total
    }

    static func format(_ minutes: Int) -> String {
        let clamped = min(1440, max(0, minutes))
        return String(format: "%02d:%02d", clamped / 60, clamped % 60)
    }

    static func validate(start: Int, end: Int) -> String? {
        if start < 0 || start > 1439 { return "Start time must be between 00:00 and 23:59" }
        if end < 1 || end > 1440 { return "End time must be between 00:01 and 24:00" }
        if end <= start { return "End time must be after start time" }
        return nil
    }
}

enum PlannerLayout {
    static func layoutDay<T: Equatable & Identifiable>(
        events: [T],
        startMinute: Int,
        endMinute: Int,
        starts: (T) -> Int,
        ends: (T) -> Int
    ) -> [PositionedBlock<T>] where T.ID == String {
        let span = max(1, endMinute - startMinute)
        func clamp(_ value: Int) -> Int { min(endMinute, max(startMinute, value)) }

        let items = events
            .map { event in (event: event, start: clamp(starts(event)), end: clamp(ends(event))) }
            .filter { $0.end > $0.start }
            .sorted {
                if $0.start != $1.start { return $0.start < $1.start }
                if $0.end != $1.end { return $0.end < $1.end }
                return $0.event.id < $1.event.id
            }

        var positioned: [PositionedBlock<T>] = []
        var cluster: [(event: T, start: Int, end: Int, lane: Int)] = []
        var clusterEnd = Int.min

        func flush() {
            var laneEnds: [Int] = []
            for index in cluster.indices {
                if let lane = laneEnds.firstIndex(where: { $0 <= cluster[index].start }) {
                    cluster[index].lane = lane
                    laneEnds[lane] = cluster[index].end
                } else {
                    cluster[index].lane = laneEnds.count
                    laneEnds.append(cluster[index].end)
                }
            }
            let lanes = max(1, laneEnds.count)
            for item in cluster {
                positioned.append(
                    PositionedBlock(
                        event: item.event,
                        lane: item.lane,
                        lanes: lanes,
                        topPct: (Double(item.start - startMinute) / Double(span)) * 100,
                        heightPct: (Double(item.end - item.start) / Double(span)) * 100
                    )
                )
            }
            cluster.removeAll()
            clusterEnd = Int.min
        }

        for item in items {
            if !cluster.isEmpty && item.start >= clusterEnd {
                flush()
            }
            cluster.append((item.event, item.start, item.end, 0))
            clusterEnd = max(clusterEnd, item.end)
        }
        if !cluster.isEmpty { flush() }
        return positioned
    }
}
