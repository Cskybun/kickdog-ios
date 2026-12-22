import SwiftUI

struct PlannerView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var day = ""
    @State private var events: [PlannerEvent] = []
    @State private var weekEvents: [PlannerEvent] = []
    @State private var todos: [Todo] = []
    @State private var editing: PlannerEvent?
    @State private var creating = false
    @State private var error: String?

    private let hourHeight: CGFloat = 56

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                weekStrip
                if let error { Text(error).font(.footnote).foregroundStyle(.red).padding(.horizontal) }
                timeline
                dueList
            }
            .padding(.vertical)
        }
        .background(KickdogTheme.background)
        .navigationTitle("Planner")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { creating = true } label: { Image(systemName: "plus") }
            }
        }
        .task {
            if day.isEmpty { day = session.today }
            await load()
        }
        .refreshable { await load() }
        .sheet(item: $editing) { event in
            PlannerEditor(day: day, event: event) { await load() }
        }
        .sheet(isPresented: $creating) {
            PlannerEditor(day: day, event: nil) { await load() }
        }
    }

    private var header: some View {
        HStack {
            Button { day = CalendarDay.addDays(day, -1); Task { await load() } } label: {
                Image(systemName: "chevron.left")
            }
            Spacer()
            VStack {
                Text(CalendarDay.weekdayWide(day)).font(.title2.bold())
                Button("Today") { day = session.today; Task { await load() } }
                    .font(.subheadline)
            }
            Spacer()
            Button { day = CalendarDay.addDays(day, 1); Task { await load() } } label: {
                Image(systemName: "chevron.right")
            }
        }
        .padding(.horizontal)
    }

    private var weekStrip: some View {
        let days = CalendarDay.weekDays(containing: day.isEmpty ? session.today : day, weekStart: session.weekStart)
        return HStack(spacing: 6) {
            ForEach(days, id: \.self) { item in
                let selected = item == day
                let hasBlocks = weekEvents.contains { $0.day == item }
                Button {
                    day = item
                    Task { await load() }
                } label: {
                    VStack(spacing: 4) {
                        Text(CalendarDay.weekdayNarrow(item)).font(.caption2)
                        Text(CalendarDay.dayNumber(item)).font(.title3.weight(.semibold))
                        Circle()
                            .fill(hasBlocks ? (selected ? Color.white : KickdogTheme.accent) : Color.clear)
                            .frame(width: 5, height: 5)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(selected ? KickdogTheme.accent : KickdogTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(selected ? Color.white : (item == session.today ? KickdogTheme.accent : KickdogTheme.label))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal)
    }

    private var range: (start: Int, end: Int) {
        var start = 6 * 60
        var end = 24 * 60
        for event in events {
            start = min(start, event.startsMinute)
            end = max(end, event.endsMinute)
        }
        start = (start / 60) * 60
        if end % 60 != 0 { end = ((end / 60) + 1) * 60 }
        end = min(1440, max(end, start + 60))
        return (start, end)
    }

    private var timeline: some View {
        let bounds = range
        let hours = Array(stride(from: bounds.start / 60, to: bounds.end / 60, by: 1))
        let blocks = PlannerLayout.layoutDay(
            events: events,
            startMinute: bounds.start,
            endMinute: bounds.end,
            starts: { $0.startsMinute },
            ends: { $0.endsMinute }
        )
        let height = CGFloat(hours.count) * hourHeight
        return HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .trailing, spacing: 0) {
                ForEach(hours, id: \.self) { hour in
                    Text(String(format: "%02d:00", hour))
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(height: hourHeight, alignment: .top)
                }
            }
            .frame(width: 44)
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    ForEach(hours, id: \.self) { hour in
                        Rectangle()
                            .fill(KickdogTheme.separator)
                            .frame(height: 1)
                            .offset(y: CGFloat(hour - bounds.start / 60) * hourHeight)
                    }
                    if events.isEmpty {
                        Text("No blocks yet. Add one to plan the day.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding()
                    }
                    ForEach(blocks, id: \.event.id) { block in
                        let width = geo.size.width / CGFloat(block.lanes)
                        Button { editing = block.event } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(PlannerTime.format(block.event.startsMinute))–\(PlannerTime.format(block.event.endsMinute))")
                                    .font(.caption2.bold())
                                    .foregroundStyle(block.event.category.color)
                                Text(block.event.title)
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(KickdogTheme.label)
                                    .lineLimit(2)
                            }
                            .padding(6)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .background(block.event.category.color.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(alignment: .leading) {
                                Rectangle().fill(block.event.category.color).frame(width: 3)
                            }
                        }
                        .buttonStyle(.plain)
                        .frame(width: max(0, width - 4), height: max(24, height * block.heightPct / 100))
                        .offset(x: CGFloat(block.lane) * width, y: height * block.topPct / 100)
                    }
                    if day == session.today {
                        let now = CalendarDay.minutesNow(timeZone: session.timeZoneIdentifier)
                        if now >= bounds.start && now <= bounds.end {
                            let y = height * CGFloat(now - bounds.start) / CGFloat(max(1, bounds.end - bounds.start))
                            HStack(spacing: 0) {
                                Circle().fill(Color.red).frame(width: 8, height: 8)
                                Rectangle().fill(Color.red).frame(height: 2)
                            }
                            .offset(y: y)
                        }
                    }
                }
            }
            .frame(height: height)
            .background(KickdogTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(.horizontal)
    }

    private var dueList: some View {
        let due = todos.filter { !$0.done && ($0.dueOn == day || (($0.dueOn ?? "9999") < day && day == session.today)) }
        return VStack(alignment: .leading, spacing: 8) {
            Text("DUE THIS DAY")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal)
            VStack(spacing: 0) {
                if due.isEmpty {
                    EmptyRow(text: "Nothing due.").padding()
                }
                ForEach(due) { todo in
                    HStack {
                        CheckButton(done: todo.done, label: "Complete \(todo.title)") {
                            Task { await complete(todo) }
                        }
                        Text(todo.title)
                        Spacer()
                    }
                    .padding(.horizontal, 8)
                }
            }
            .background(KickdogTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal)
        }
    }

    private func load() async {
        if day.isEmpty { day = session.today }
        error = nil
        do {
            let week = CalendarDay.weekDays(containing: day, weekStart: session.weekStart)
            async let dayEvents = session.client.listPlannerEvents(from: day, to: day)
            async let rangeEvents = session.client.listPlannerEvents(from: week.first, to: week.last)
            async let todoList = session.client.listTodos()
            events = try await dayEvents
            weekEvents = try await rangeEvents
            todos = try await todoList
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func complete(_ todo: Todo) async {
        _ = try? await session.client.updateTodo(id: todo.id, done: true)
        await load()
    }
}

struct PlannerEditor: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss
    var day: String
    var event: PlannerEvent?
    var onChange: () async -> Void

    @State private var title = ""
    @State private var notes = ""
    @State private var start = "09:00"
    @State private var end = "10:00"
    @State private var category: PlannerCategory = .focus
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextField("Start", text: $start)
                TextField("End", text: $end)
                Picker("Category", selection: $category) {
                    ForEach(PlannerCategory.allCases) { item in
                        Text(item.label).tag(item)
                    }
                }
                TextField("Notes", text: $notes, axis: .vertical)
                if let error { Text(error).foregroundStyle(.red) }
                if event != nil {
                    Button("Delete", role: .destructive) { Task { await remove() } }
                }
            }
            .navigationTitle(event == nil ? "New block" : "Edit block")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { Task { await save() } } }
            }
            .onAppear {
                if let event {
                    title = event.title
                    notes = event.notes
                    start = PlannerTime.format(event.startsMinute)
                    end = event.endsMinute >= 1440 ? "24:00" : PlannerTime.format(event.endsMinute)
                    category = event.category
                }
            }
        }
    }

    private func save() async {
        guard let starts = PlannerTime.parse(start), let ends = PlannerTime.parse(end) else {
            error = "Use HH:MM times."
            return
        }
        if let problem = PlannerTime.validate(start: starts, end: ends) {
            error = problem
            return
        }
        do {
            if let event {
                _ = try await session.client.updatePlannerEvent(id: event.id, day: day, startsMinute: starts, endsMinute: ends, title: title, notes: notes, category: category)
            } else {
                _ = try await session.client.createPlannerEvent(day: day, startsMinute: starts, endsMinute: ends, title: title, notes: notes, category: category)
            }
            await onChange()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func remove() async {
        guard let event else { return }
        do {
            try await session.client.deletePlannerEvent(id: event.id)
            await onChange()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
