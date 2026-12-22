import XCTest
@testable import Kickdog

final class PlannerLayoutTests: XCTestCase {
    func testParseAndFormatMinutes() {
        XCTAssertEqual(PlannerTime.parse("09:00"), 540)
        XCTAssertEqual(PlannerTime.parse("24:00"), 1440)
        XCTAssertNil(PlannerTime.parse("9"))
        XCTAssertEqual(PlannerTime.format(540), "09:00")
        XCTAssertEqual(PlannerTime.format(1440), "24:00")
    }

    func testOverlappingBlocksShareLanes() {
        let events = [
            PlannerEvent(id: "a", day: "2026-12-22", startsMinute: 540, endsMinute: 600, title: "A", notes: "", category: .focus, createdAt: "", updatedAt: ""),
            PlannerEvent(id: "b", day: "2026-12-22", startsMinute: 570, endsMinute: 630, title: "B", notes: "", category: .work, createdAt: "", updatedAt: "")
        ]
        let blocks = PlannerLayout.layoutDay(
            events: events,
            startMinute: 360,
            endMinute: 1440,
            starts: { $0.startsMinute },
            ends: { $0.endsMinute }
        )
        XCTAssertEqual(blocks.count, 2)
        XCTAssertEqual(Set(blocks.map(\.lane)), [0, 1])
        XCTAssertEqual(blocks.map(\.lanes), [2, 2])
    }

    func testHabitStreakCountsThroughYesterday() {
        let checked: Set<String> = ["2026-12-20", "2026-12-21"]
        XCTAssertEqual(Metrics.habitStreak(checked: checked, today: "2026-12-22"), 2)
        XCTAssertEqual(Metrics.bestStreak(checked: checked), 2)
    }
}
