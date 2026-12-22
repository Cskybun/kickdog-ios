import SwiftUI
import UIKit

struct HabitsView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var habits: [Habit] = []
    @State private var logs: [String: [HabitLog]] = [:]
    @State private var name = ""
    @State private var error: String?
    @State private var expanded: Set<String> = []

    var body: some View {
        List {
            if let error { ErrorBanner(message: error) }
            Section {
                TextField("New habit", text: $name)
                Button("Add") { Task { await add() } }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Section("Today") {
                ForEach(habits) { habit in
                    habitRow(habit)
                }
            }
        }
        .navigationTitle("Habits")
        .kickdogScreen()
        .refreshable { await load() }
        .task { await load() }
    }

    private func habitRow(_ habit: Habit) -> some View {
        let checked = Set((logs[habit.id] ?? []).map(\.occurredOn))
        let days = CalendarDay.recentDays(today: session.today, count: 7)
        let heat = CalendarDay.recentDays(today: session.today, count: 35)
        let last30 = CalendarDay.recentDays(today: session.today, count: 30)
        let streak = Metrics.habitStreak(checked: checked, today: session.today)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(habit.name).font(.headline)
                if streak > 0 { StatusBadge(text: "\(streak)-day streak", tint: KickdogTheme.success) }
                Spacer()
                Button(role: .destructive) {
                    Task { await remove(habit) }
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
            }
            Text("Best \(Metrics.bestStreak(checked: checked)) · \(Metrics.percent(Metrics.checkRate(checked: checked, days: last30)))% over 30 days")
                .font(.footnote)
                .foregroundStyle(.secondary)
            HStack(spacing: 0) {
                ForEach(days, id: \.self) { day in
                    Button {
                        Task { await toggle(habit, day: day, checked: checked.contains(day)) }
                    } label: {
                        Circle()
                            .fill(checked.contains(day) ? KickdogTheme.accent : Color(.tertiarySystemFill))
                            .overlay {
                                if day == session.today {
                                    Circle().strokeBorder(KickdogTheme.accent, lineWidth: 2)
                                }
                            }
                            .frame(width: 14, height: 14)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(habit.name) on \(day)")
                }
            }
            Button(expanded.contains(habit.id) ? "Hide 5 weeks" : "5 weeks") {
                if expanded.contains(habit.id) { expanded.remove(habit.id) } else { expanded.insert(habit.id) }
            }
            .font(.footnote)
            if expanded.contains(habit.id) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(10), spacing: 3), count: 7), spacing: 3) {
                    ForEach(heat, id: \.self) { day in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(checked.contains(day) ? KickdogTheme.accent : Color(.tertiarySystemFill))
                            .frame(width: 10, height: 10)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func load() async {
        do {
            habits = try await session.client.listHabits()
            var next: [String: [HabitLog]] = [:]
            for habit in habits {
                next[habit.id] = try await session.client.listHabitLogs(habitId: habit.id)
            }
            logs = next
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func add() async {
        do {
            _ = try await session.client.createHabit(name: name.trimmingCharacters(in: .whitespacesAndNewlines))
            name = ""
            await load()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func toggle(_ habit: Habit, day: String, checked: Bool) async {
        do {
            if checked, let log = logs[habit.id]?.first(where: { $0.occurredOn == day }) {
                try await session.client.deleteHabitLog(habitId: habit.id, logId: log.id)
            } else if !checked {
                _ = try await session.client.logHabit(habitId: habit.id, day: day)
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            await load()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func remove(_ habit: Habit) async {
        do {
            try await session.client.deleteHabit(id: habit.id)
            await load()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
