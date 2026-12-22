import SwiftUI

// MARK: - Today ("My day")

/// Overdue, due today, planned for today, done today, then suggestions.
struct TodayView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    var newTask: (String, TaskStatus) -> Void
    @Binding var editing: UUID?
    @State private var showDone = true

    private var theme: Theme { settings.themeValue }
    private var yellow: Color { Color(hex: theme.accents["yellow"] ?? theme.accent) }

    var body: some View {
        let today = TaskStore.today
        let open = store.tasks.filter { $0.status != .done }
        let overdue = open.filter { t in t.due.map { TaskStore.day($0) < today } ?? false }
            .sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
        let dueToday = open.filter { t in t.due.map { TaskStore.day($0) == today } ?? false }
            .sorted { $0.created < $1.created }
        let shown = Set((overdue + dueToday).map(\.id))
        let planned = open.filter { store.isPlanned($0) && !shown.contains($0.id) }
            .sorted { ($0.planned ?? .distantPast, $0.created) < ($1.planned ?? .distantPast, $1.created) }
        let doneToday = store.tasks(.done) { t in t.completed.map { TaskStore.day($0) == today } ?? false }
        let onToday = shown.union(planned.map(\.id))
        let upNext = open.filter { t in
            guard !onToday.contains(t.id) else { return false }
            if let d = t.due { return Due.urgency(d) == .soon }
            return t.status == .doing
        }
        .sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }

        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if !overdue.isEmpty {
                    header("Overdue", Color(hex: theme.focus), overdue.count)
                    rows(overdue)
                }
                if !dueToday.isEmpty {
                    header("Due today", yellow, dueToday.count)
                    rows(dueToday)
                }
                header("Planned", theme.accentC, planned.count)
                rows(planned)
                NewRow(prompt: "Plan something for today", theme: theme) { newTask($0, .todo) }
                if overdue.isEmpty && dueToday.isEmpty && planned.isEmpty {
                    Text(upNext.isEmpty
                         ? "A clear day. Add something above, or pick tasks from any list with \u{2600}."
                         : "Nothing planned yet. Pick a few from Up next below.")
                        .font(ui(12.5)).foregroundStyle(theme.inkDimC)
                        .padding(.leading, 12).padding(.top, 6)
                }

                if !doneToday.isEmpty {
                    Button { showDone.toggle() } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold))
                                .rotationEffect(.degrees(showDone ? 90 : 0))
                                .foregroundStyle(theme.inkDimC).frame(width: 12)
                            Pill(text: "Done today", color: Color(hex: theme.short), theme: theme, dot: true)
                            Text("\(doneToday.count)").font(ui(12)).foregroundStyle(theme.inkDimC)
                            Spacer()
                        }
                        .padding(.top, 20).padding(.bottom, 6)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if showDone { rows(doneToday) }
                }

                if !upNext.isEmpty {
                    HStack(spacing: 8) {
                        Text("Up next").font(ui(15, .semibold))
                        Text("due this week, or in progress").font(ui(12)).foregroundStyle(theme.inkDimC)
                        Spacer()
                    }
                    .padding(.top, 30).padding(.bottom, 6)
                    ForEach(upNext) { t in UpNextRow(task: t) { editing = t.id } }
                }
            }
            .padding(.bottom, 24)
        }
        .scrollIndicators(.never)
    }

    private func header(_ name: String, _ color: Color, _ count: Int) -> some View {
        HStack(spacing: 8) {
            Pill(text: name, color: color, theme: theme, dot: true)
            Text("\(count)").font(ui(12)).foregroundStyle(theme.inkDimC)
            Spacer()
        }
        .padding(.top, 18).padding(.bottom, 6).padding(.leading, 20)
    }

    @ViewBuilder
    private func rows(_ items: [TaskItem]) -> some View {
        ForEach(items) { t in
            TaskRow(task: t) { editing = t.id }
                .id("\(t.status)-\(t.id)")
                .draggable(t.id.uuidString)
        }
    }
}

/// Suggestion row with a one-click "add to today".
struct UpNextRow: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    let task: TaskItem
    var open: () -> Void
    @State private var hover = false

    private var theme: Theme { settings.themeValue }

    var body: some View {
        let subject = store.subject(task.subjectID)
        HStack(spacing: 10) {
            Button { store.plan(task.id, true) } label: {
                HStack(spacing: 4) {
                    Image(systemName: "sun.max").font(.system(size: 11))
                    Text("Add").font(ui(11.5, .medium))
                }
                .foregroundStyle(hover ? Color(hex: theme.accents["yellow"] ?? theme.accent) : theme.inkDimC)
            }
            .buttonStyle(GhostButtonStyle(theme: theme))
            .help("Add to Today")
            Text(task.title).font(ui(13.5)).lineLimit(1)
            if let s = subject { Pill(text: s.name, color: theme.subjectColor(s), theme: theme) }
            if task.status == .doing { Pill(text: "Working on", color: theme.statusColor(.doing), theme: theme, dot: true) }
            Spacer()
            if let d = task.due {
                Text(Due.label(d).capitalized).font(ui(12)).foregroundStyle(theme.inkDimC)
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 4).fill(hover ? theme.hoverC : .clear))
        .overlay(alignment: .bottom) { Rectangle().fill(theme.lineC).frame(height: 1) }
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .onHover { hover = $0 }
        .contextMenu { TaskMenu(task: task, open: open) }
    }
}

// MARK: - Calendar

/// Month grid of tasks by due date. Drag a task to another day to move it.
struct TaskCalendar: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    var keep: (TaskItem) -> Bool
    var filter: TaskFilter
    @Binding var editing: UUID?
    @State private var month = Calendar.current.dateInterval(of: .month, for: Date())?.start ?? Date()

    private var theme: Theme { settings.themeValue }
    private var cal: Calendar { Calendar.current }

    private var days: [Date] {
        let first = month
        let weekday = cal.component(.weekday, from: first)
        let lead = (weekday - cal.firstWeekday + 7) % 7
        let start = cal.date(byAdding: .day, value: -lead, to: first) ?? first
        return (0..<42).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    var body: some View {
        let byDay = Dictionary(grouping: store.tasks.filter { keep($0) && $0.due != nil }) { TaskStore.day($0.due!) }
        let undated = store.tasks.filter { keep($0) && $0.due == nil && $0.status != .done }.count

        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Text(month.formatted(.dateTime.month(.wide).year())).font(ui(16, .semibold))
                Spacer()
                if undated > 0 {
                    Text("\(undated) without a due date").font(ui(11.5)).foregroundStyle(theme.inkDimC)
                        .padding(.trailing, 8)
                }
                Button { shift(-1) } label: { Image(systemName: "chevron.left").font(.system(size: 11, weight: .semibold)) }
                    .buttonStyle(GhostButtonStyle(theme: theme)).help("Previous month")
                Button("Today") { month = cal.dateInterval(of: .month, for: Date())?.start ?? Date() }
                    .buttonStyle(GhostButtonStyle(theme: theme)).font(ui(12))
                Button { shift(1) } label: { Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)) }
                    .buttonStyle(GhostButtonStyle(theme: theme)).help("Next month")
            }
            .foregroundStyle(theme.inkC)

            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    Text(cal.shortWeekdaySymbols[(i + cal.firstWeekday - 1) % 7])
                        .font(ui(11)).foregroundStyle(theme.inkDimC)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.leading, 6)
                }
            }

            GeometryReader { g in
                let cellH = g.size.height / 6
                VStack(spacing: 0) {
                    ForEach(0..<6, id: \.self) { r in
                        HStack(spacing: 0) {
                            ForEach(0..<7, id: \.self) { c in
                                let day = days[r * 7 + c]
                                DayCell(day: day,
                                        inMonth: cal.isDate(day, equalTo: month, toGranularity: .month),
                                        tasks: (byDay[TaskStore.day(day)] ?? []).sorted { a, b in
                                            (a.status == .done ? 1 : 0, a.created) < (b.status == .done ? 1 : 0, b.created)
                                        },
                                        height: cellH,
                                        editing: $editing,
                                        add: { add(on: day) })
                            }
                        }
                    }
                }
                .overlay(Rectangle().strokeBorder(theme.lineC, lineWidth: 1))
            }
        }
        .padding(.bottom, 10)
    }

    private func shift(_ n: Int) {
        month = cal.date(byAdding: .month, value: n, to: month) ?? month
    }

    private func add(on day: Date) {
        var subject: UUID? = nil
        if case .subject(let id) = filter { subject = id }
        let t = store.addTask("Untitled", subject: subject, due: TaskStore.day(day))
        editing = t.id
    }
}

struct DayCell: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    let day: Date
    let inMonth: Bool
    let tasks: [TaskItem]
    let height: CGFloat
    @Binding var editing: UUID?
    var add: () -> Void
    @State private var hover = false
    @State private var targeted = false
    @State private var showAll = false

    private var theme: Theme { settings.themeValue }

    var body: some View {
        let isToday = TaskStore.day(day) == TaskStore.today
        let fit = max(0, Int((height - 30) / 21))
        let visible = tasks.count > fit ? max(0, fit - 1) : tasks.count
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(ui(12, isToday ? .bold : .regular))
                    .foregroundStyle(isToday ? (theme.isDark ? theme.borderC : .white) : (inMonth ? theme.inkC : theme.inkDimC.opacity(0.6)))
                    .frame(minWidth: 20, minHeight: 20)
                    .background(Circle().fill(isToday ? Color(hex: theme.focus) : .clear))
                Spacer(minLength: 0)
                if hover {
                    Button(action: add) { Image(systemName: "plus").font(.system(size: 10, weight: .semibold)) }
                        .buttonStyle(GhostButtonStyle(theme: theme))
                        .foregroundStyle(theme.inkDimC)
                        .help("New task due this day")
                }
            }
            ForEach(tasks.prefix(visible)) { t in CalendarPill(task: t) { editing = t.id } }
            if tasks.count > visible {
                Button("+\(tasks.count - visible) more") { showAll = true }
                    .buttonStyle(.plain).font(ui(11)).foregroundStyle(theme.inkDimC)
                    .padding(.leading, 4)
                    .popover(isPresented: $showAll, arrowEdge: .bottom) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(day.formatted(.dateTime.weekday(.wide).month().day()))
                                .font(ui(12, .semibold)).foregroundStyle(theme.inkDimC).padding(.bottom, 2)
                            ForEach(tasks) { t in CalendarPill(task: t) { showAll = false; editing = t.id } }
                        }
                        .padding(10).frame(width: 220).background(theme.panelC)
                    }
            }
            Spacer(minLength: 0)
        }
        .padding(4)
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height, alignment: .topLeading)
        .background(targeted ? theme.accentC.opacity(0.15) : (inMonth ? Color.clear : theme.inkC.opacity(0.025)))
        .overlay(Rectangle().stroke(theme.lineC, lineWidth: 0.5))
        .contentShape(Rectangle())
        .onHover { hover = $0 }
        .dropDestination(for: String.self) { ids, _ in
            for s in ids { if let id = UUID(uuidString: s) { store.setDue(id, day) } }
            return true
        } isTargeted: { targeted = $0 }
    }
}

struct CalendarPill: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    let task: TaskItem
    var open: () -> Void
    @State private var hover = false

    private var theme: Theme { settings.themeValue }

    var body: some View {
        let subject = store.subject(task.subjectID)
        let done = task.status == .done
        let c = subject.map { theme.subjectColor($0) } ?? theme.inkDimC
        HStack(spacing: 4) {
            if store.activeID == task.id {
                Image(systemName: "play.fill").font(.system(size: 7)).foregroundStyle(theme.accentC)
            }
            Text(task.title)
                .font(ui(11, .medium))
                .strikethrough(done, color: theme.inkDimC)
                .foregroundStyle(done ? theme.inkDimC : theme.inkC)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 5).padding(.vertical, 2.5)
        .background(RoundedRectangle(cornerRadius: 3).fill(c.opacity(done ? 0.1 : (hover ? 0.4 : 0.28))))
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .onHover { hover = $0 }
        .draggable(task.id.uuidString)
        .contextMenu { TaskMenu(task: task, open: open) }
        .help(task.title)
    }
}
