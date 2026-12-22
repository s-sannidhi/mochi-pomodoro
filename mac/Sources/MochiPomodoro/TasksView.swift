import SwiftUI

/// Which tasks the board shows.
enum TaskFilter: Hashable {
    case today, all, dueSoon, unsorted
    case subject(UUID)
}

extension Theme {
    func subjectColor(_ s: Subject?) -> Color {
        guard let s else { return inkDimC }
        return Color(hex: accents[s.color] ?? accent)
    }
    static let subjectColors = ["blue", "mauve", "pink", "red", "peach", "yellow", "green", "teal"]
}

// MARK: - Notion-ish styling

/// Clean system type for the tasks workspace (the timer keeps its pixel look).
func ui(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight) }

extension Theme {
    /// Hairline divider colour.
    var lineC: Color { inkC.opacity(isDark ? 0.09 : 0.1) }
    /// Row / button hover wash.
    var hoverC: Color { inkC.opacity(isDark ? 0.06 : 0.05) }

    func statusColor(_ s: TaskStatus) -> Color {
        switch s {
        case .todo: return inkDimC
        case .doing: return Color(hex: long)
        case .done: return Color(hex: short)
        }
    }
}

/// Soft tinted label, like a Notion select option.
struct Pill: View {
    var text: String
    var color: Color
    var theme: Theme
    var dot = false

    var body: some View {
        HStack(spacing: 5) {
            if dot { Circle().fill(color).frame(width: 6, height: 6) }
            Text(text).font(ui(11.5, .medium)).lineLimit(1)
        }
        .foregroundStyle(theme.inkC)
        .padding(.horizontal, 7).padding(.vertical, 2.5)
        .background(RoundedRectangle(cornerRadius: 4).fill(color.opacity(theme.isDark ? 0.28 : 0.22)))
    }
}

/// Thin rounded progress bar.
struct SlimBar: View {
    var fraction: Double
    var color: Color
    var theme: Theme
    var height: CGFloat = 4

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(theme.inkC.opacity(0.1))
                Capsule().fill(color).frame(width: g.size.width * max(0, min(1, fraction)))
            }
        }
        .frame(height: height)
    }
}

/// Round checkbox that fills in when the task is done.
struct DoneCircle: View {
    var done: Bool
    var theme: Theme
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().strokeBorder(done ? Color(hex: theme.short) : theme.inkDimC.opacity(0.6), lineWidth: 1.5)
                if done {
                    Circle().fill(Color(hex: theme.short))
                    Image(systemName: "checkmark").font(.system(size: 8, weight: .heavy)).foregroundStyle(theme.bgC)
                }
            }
            .frame(width: 15, height: 15)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(done ? "Mark not done" : "Mark done")
    }
}

/// Plain text button that gets a soft wash on hover.
struct GhostButtonStyle: ButtonStyle {
    var theme: Theme
    func makeBody(configuration: Configuration) -> some View {
        GhostBody(configuration: configuration, theme: theme)
    }
    private struct GhostBody: View {
        let configuration: Configuration
        let theme: Theme
        @State private var hover = false
        var body: some View {
            configuration.label
                .padding(.horizontal, 6).padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 4).fill(hover || configuration.isPressed ? theme.hoverC : .clear))
                .contentShape(Rectangle())
                .onHover { hover = $0 }
        }
    }
}

/// Notion-style dropdown: shows a custom label, opens a small list of options.
struct OptionPicker<Label: View>: View {
    struct Option: Identifiable {
        let id = UUID()
        var title: String
        var color: Color?
        var selected: Bool
        var action: () -> Void
    }
    var theme: Theme
    var options: [Option]
    @ViewBuilder var label: () -> Label
    @State private var open = false

    var body: some View {
        Button { open.toggle() } label: { label() }
            .buttonStyle(GhostButtonStyle(theme: theme))
            .padding(.leading, -6)
            .popover(isPresented: $open, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(options) { o in
                        Button { o.action(); open = false } label: {
                            HStack(spacing: 8) {
                                if let c = o.color {
                                    Pill(text: o.title, color: c, theme: theme)
                                } else {
                                    Text(o.title).font(ui(13)).foregroundStyle(theme.inkDimC)
                                }
                                Spacer(minLength: 12)
                                if o.selected {
                                    Image(systemName: "checkmark").font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(theme.inkDimC)
                                }
                            }
                            .frame(minWidth: 160)
                        }
                        .buttonStyle(GhostButtonStyle(theme: theme))
                    }
                }
                .padding(6)
                .background(theme.panelC)
            }
    }
}

enum TaskViewMode: String { case table, board, calendar }

// MARK: - sidebar

/// Where the main window is: the focus timer or one of the task lists.
enum AppPage: Hashable, RawRepresentable {
    case focus
    case tasks(TaskFilter)

    init?(rawValue: String) {
        switch rawValue {
        case "focus", "timer": self = .focus
        case "today", "tasks": self = .tasks(.today)
        case "all": self = .tasks(.all)
        case "dueSoon": self = .tasks(.dueSoon)
        case "unsorted": self = .tasks(.unsorted)
        default:
            guard rawValue.hasPrefix("subject:"), let id = UUID(uuidString: String(rawValue.dropFirst(8))) else { return nil }
            self = .tasks(.subject(id))
        }
    }

    var rawValue: String {
        switch self {
        case .focus: return "focus"
        case .tasks(.today): return "today"
        case .tasks(.all): return "all"
        case .tasks(.dueSoon): return "dueSoon"
        case .tasks(.unsorted): return "unsorted"
        case .tasks(.subject(let id)): return "subject:\(id.uuidString)"
        }
    }
}

/// The one sidebar: Mochi, focus, task lists, subjects, settings.
struct AppSidebar: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var engine: PomodoroEngine
    @EnvironmentObject var store: TaskStore
    @Binding var page: AppPage
    var openSettings: () -> Void
    @State private var adding = false
    @State private var newName = ""
    @State private var renaming: UUID?
    @State private var renameText = ""
    @FocusState private var fieldFocused: Bool

    private var theme: Theme { settings.themeValue }

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            // brand
            HStack(spacing: 9) {
                SpriteView(mascot: settings.mascot, pose: .idle, palette: theme.spritePalette(cat: settings.catColor), scale: 1)
                    .frame(width: 22, height: 20)
                Text("Mochi").font(ui(14, .semibold))
                Spacer()
            }
            .padding(.horizontal, 8).padding(.bottom, 10)

            Button { NotificationCenter.default.post(name: .quickCapture, object: nil) } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill").font(.system(size: 13)).foregroundStyle(theme.accentC).frame(width: 16)
                    Text("New task").font(ui(13))
                    Spacer(minLength: 4)
                    if let k = HotKey.choice(settings.captureKey) {
                        Text(k.label).font(ui(10.5)).foregroundStyle(theme.inkDimC.opacity(0.8))
                    }
                }
                .padding(.horizontal, 8).padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(SidebarRowStyle(theme: theme))
            .help("Add a task from anywhere")
            .padding(.bottom, 8)

            focusRow
            row(.today, "Today", icon: "sun.max", count: open { store.isToday($0) })
            row(.all, "All tasks", icon: "tray.full", count: open { _ in true })
            row(.dueSoon, "Due soon", icon: "calendar", count: open(isDueSoon))
            if store.tasks.contains(where: { $0.subjectID == nil }) && !store.subjects.isEmpty {
                row(.unsorted, "No subject", icon: "questionmark.square.dashed", count: open { $0.subjectID == nil })
            }

            HStack {
                Text("Subjects").font(ui(11, .semibold)).foregroundStyle(theme.inkDimC)
                Spacer()
                Button { startAdding() } label: {
                    Image(systemName: "plus").font(.system(size: 11, weight: .semibold)).foregroundStyle(theme.inkDimC)
                }
                .buttonStyle(GhostButtonStyle(theme: theme))
                .help("New subject")
            }
            .padding(.leading, 8).padding(.top, 18).padding(.bottom, 3)

            ScrollView {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(store.subjects) { s in
                        if renaming == s.id {
                            nameField($renameText) { commitRename(s) }
                        } else {
                            subjectRow(s).contextMenu { subjectMenu(s) }
                        }
                    }
                    if adding {
                        nameField($newName) { commitAdd() }
                    } else {
                        Button { startAdding() } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus").font(.system(size: 11)).frame(width: 16)
                                Text("New subject").font(ui(13))
                                Spacer()
                            }
                            .foregroundStyle(theme.inkDimC)
                        }
                        .buttonStyle(GhostButtonStyle(theme: theme))
                    }
                }
            }
            .scrollIndicators(.never)
            Spacer(minLength: 0)
            if store.subjects.isEmpty {
                Text("Subjects group your tasks: a class, a project, chores\u{2026}")
                    .font(ui(11)).foregroundStyle(theme.inkDimC)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(8)
            }
            Button(action: openSettings) {
                HStack(spacing: 8) {
                    Image(systemName: "gearshape").font(.system(size: 12)).foregroundStyle(theme.inkDimC).frame(width: 16)
                    Text("Settings").font(ui(13))
                    Spacer()
                }
                .padding(.horizontal, 8).padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(SidebarRowStyle(theme: theme))
            .help("Settings (\u{2318},)")
        }
        .padding(.horizontal, 10)
        .padding(.top, 42)          // clear the window buttons
        .padding(.bottom, 12)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var filter: TaskFilter? {
        if case .tasks(let f) = page { return f }
        return nil
    }

    /// Focus, with the time left while a block is going.
    private var focusRow: some View {
        let on = page == .focus
        let live = engine.isRunning || engine.remaining < engine.length(engine.phase)
        return Button { page = .focus } label: {
            HStack(spacing: 8) {
                Image(systemName: "timer").font(.system(size: 12)).foregroundStyle(theme.inkDimC).frame(width: 16)
                Text("Focus").font(ui(13, on ? .semibold : .regular))
                Spacer(minLength: 4)
                if live {
                    HStack(spacing: 4) {
                        if !engine.isRunning { Image(systemName: "pause.fill").font(.system(size: 7)) }
                        Text(PomodoroEngine.format(engine.remaining)).font(ui(11, .medium)).monospacedDigit()
                    }
                    .foregroundStyle(theme.phaseColor(engine.phase))
                }
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 5).fill(on ? theme.hoverC.opacity(1.8) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(SidebarRowStyle(theme: theme))
        .help("Focus timer (\u{2318}1)")
    }

    private func startAdding() { adding = true; newName = ""; fieldFocused = true }

    private func isDueSoon(_ t: TaskItem) -> Bool {
        guard let d = t.due else { return false }
        return Due.urgency(d) != .later
    }

    private func open(_ keep: (TaskItem) -> Bool) -> Int {
        store.tasks.filter { $0.status != .done && keep($0) }.count
    }

    private func row(_ f: TaskFilter, _ title: String, icon: String, count: Int) -> some View {
        let on = filter == f
        return Button { page = .tasks(f) } label: {
            HStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 12)).foregroundStyle(theme.inkDimC).frame(width: 16)
                Text(title).font(ui(13, on ? .semibold : .regular)).lineLimit(1)
                Spacer(minLength: 4)
                if count > 0 { Text("\(count)").font(ui(11)).foregroundStyle(theme.inkDimC) }
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 5).fill(on ? theme.hoverC.opacity(1.8) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(SidebarRowStyle(theme: theme))
    }

    private func subjectRow(_ s: Subject) -> some View {
        let on = filter == .subject(s.id)
        let p = store.progress { $0.subjectID == s.id }
        let c = theme.subjectColor(s)
        return Button { page = .tasks(.subject(s.id)) } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 3).fill(c.opacity(0.85)).frame(width: 12, height: 12).frame(width: 16)
                    Text(s.name).font(ui(13, on ? .semibold : .regular)).lineLimit(1)
                    Spacer(minLength: 4)
                    if p.total > 0 { Text("\(p.done)/\(p.total)").font(ui(11)).foregroundStyle(theme.inkDimC) }
                }
                if p.total > 0 {
                    SlimBar(fraction: Double(p.done) / Double(p.total), color: c, theme: theme, height: 3)
                        .padding(.leading, 24)
                }
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 5).fill(on ? theme.hoverC.opacity(1.8) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(SidebarRowStyle(theme: theme))
    }

    private func nameField(_ text: Binding<String>, commit: @escaping () -> Void) -> some View {
        TextField("", text: text, prompt: Text("Subject name").foregroundStyle(theme.inkDimC))
            .textFieldStyle(.plain)
            .font(ui(13))
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 5).fill(theme.bg2C))
            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(theme.accentC.opacity(0.7), lineWidth: 1))
            .focused($fieldFocused)
            .onSubmit(commit)
            .onExitCommand { adding = false; renaming = nil }
            .onAppear { fieldFocused = true }
    }

    @ViewBuilder
    private func subjectMenu(_ s: Subject) -> some View {
        Button("Rename") { renaming = s.id; renameText = s.name; fieldFocused = true }
        Menu("Color") {
            ForEach(Theme.subjectColors, id: \.self) { c in
                Button { var n = s; n.color = c; store.updateSubject(n) } label: {
                    Text((s.color == c ? "\u{2713} " : "   ") + c.capitalized)
                }
            }
        }
        Divider()
        Button("Delete Subject") { store.deleteSubject(s.id) }
    }

    private func commitAdd() {
        let name = newName.trimmingCharacters(in: .whitespaces)
        adding = false
        guard !name.isEmpty else { return }
        let color = Theme.subjectColors[store.subjects.count % Theme.subjectColors.count]
        let s = store.addSubject(name, color: color)
        page = .tasks(.subject(s.id))
    }

    private func commitRename(_ s: Subject) {
        let name = renameText.trimmingCharacters(in: .whitespaces)
        renaming = nil
        guard !name.isEmpty else { return }
        var n = s; n.name = name
        store.updateSubject(n)
    }
}

/// Sidebar rows: soft wash on hover.
struct SidebarRowStyle: ButtonStyle {
    var theme: Theme
    func makeBody(configuration: Configuration) -> some View { RowBody(configuration: configuration, theme: theme) }
    private struct RowBody: View {
        let configuration: Configuration
        let theme: Theme
        @State private var hover = false
        var body: some View {
            configuration.label
                .background(RoundedRectangle(cornerRadius: 5).fill(hover ? theme.hoverC : .clear))
                .onHover { hover = $0 }
        }
    }
}

// MARK: - workspace (title, view tabs, table / board)

struct Workspace: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    var filter: TaskFilter
    @Binding var mode: TaskViewMode
    @Binding var editing: UUID?

    private var theme: Theme { settings.themeValue }

    private var title: String {
        switch filter {
        case .today: return "Today"
        case .all: return "All tasks"
        case .dueSoon: return "Due soon"
        case .unsorted: return "No subject"
        case .subject(let id): return store.subject(id)?.name ?? "Tasks"
        }
    }

    private var icon: String {
        switch filter {
        case .today: return "sun.max"
        case .all: return "tray.full"
        case .dueSoon: return "calendar"
        case .unsorted: return "questionmark.square.dashed"
        case .subject: return ""
        }
    }

    func keep(_ t: TaskItem) -> Bool {
        switch filter {
        case .today: return store.isToday(t)
        case .all: return true
        case .dueSoon: return t.due.map { Due.urgency($0) != .later } ?? false
        case .unsorted: return t.subjectID == nil
        case .subject(let id): return t.subjectID == id
        }
    }

    /// Defaults for a task created in this view.
    func newTask(_ title: String, _ status: TaskStatus) {
        var subject: UUID? = nil
        var due: Date? = nil
        if case .subject(let id) = filter { subject = id }
        if filter == .dueSoon { due = Calendar.current.startOfDay(for: Date()) }
        let t = store.addTask(title, subject: subject, status: status, due: due)
        if filter == .today { store.plan(t.id, true) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // page title
            HStack(alignment: .center, spacing: 12) {
                if case .subject(let id) = filter {
                    RoundedRectangle(cornerRadius: 6).fill(theme.subjectColor(store.subject(id)).opacity(0.85))
                        .frame(width: 26, height: 26)
                } else {
                    Image(systemName: icon).font(.system(size: 22)).foregroundStyle(theme.inkDimC)
                }
                Text(title).font(ui(28, .bold)).lineLimit(1)
                if filter == .today {
                    Text(Date().formatted(.dateTime.weekday(.wide).month(.wide).day()))
                        .font(ui(14)).foregroundStyle(theme.inkDimC)
                        .padding(.top, 6)
                }
                Spacer()
            }
            .padding(.top, 4)

            // progress line
            let p = store.progress(keep)
            HStack(spacing: 10) {
                if p.total > 0 {
                    SlimBar(fraction: Double(p.done) / Double(p.total), color: Color(hex: theme.short), theme: theme, height: 5)
                        .frame(width: 160)
                    Text(p.done == p.total ? "All done \u{2014} nice." : "\(p.done) of \(p.total) done\(filter == .today ? " today" : "")")
                        .font(ui(12)).foregroundStyle(theme.inkDimC)
                } else {
                    Text(filter == .today ? "Nothing on today yet" : "No tasks yet").font(ui(12)).foregroundStyle(theme.inkDimC)
                }
                Spacer()
            }
            .padding(.top, 8)

            // view tabs
            HStack(spacing: 2) {
                if filter == .today {
                    tabLabel("My day", "sun.max", on: true)
                } else {
                    tab(.table, "Table", "tablecells")
                    tab(.board, "Board", "rectangle.split.3x1")
                    tab(.calendar, "Calendar", "calendar")
                }
                Spacer()
                Button { newTask("Untitled", .todo); editing = store.tasks.last?.id } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus").font(.system(size: 11, weight: .bold))
                        Text("New").font(ui(12.5, .semibold))
                    }
                    .foregroundStyle(theme.isDark ? theme.borderC : .white)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color(hex: theme.long)))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("New task")
            }
            .padding(.top, 18)
            Rectangle().fill(theme.lineC).frame(height: 1)

            Group {
                if filter == .today {
                    TodayView(newTask: newTask, editing: $editing)
                } else if mode == .table {
                    TaskTable(keep: keep, newTask: newTask, editing: $editing)
                } else if mode == .board {
                    TaskBoard(keep: keep, newTask: newTask, editing: $editing)
                } else {
                    TaskCalendar(keep: keep, filter: filter, editing: $editing)
                }
            }
            .padding(.top, 10)
        }
    }

    private func tabLabel(_ name: String, _ symbol: String, on: Bool) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: symbol).font(.system(size: 11))
                Text(name).font(ui(13, on ? .semibold : .regular))
            }
            .foregroundStyle(on ? theme.inkC : theme.inkDimC)
            .padding(.horizontal, 6)
            Rectangle().fill(on ? theme.inkC : .clear).frame(height: 2)
        }
        .fixedSize()
    }

    private func tab(_ m: TaskViewMode, _ name: String, _ symbol: String) -> some View {
        let on = mode == m
        return Button { mode = m } label: {
            VStack(spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: symbol).font(.system(size: 11))
                    Text(name).font(ui(13, on ? .semibold : .regular))
                }
                .foregroundStyle(on ? theme.inkC : theme.inkDimC)
                .padding(.horizontal, 6)
                Rectangle().fill(on ? theme.inkC : .clear).frame(height: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize()
    }
}

// MARK: - table view

struct TaskTable: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    var keep: (TaskItem) -> Bool
    var newTask: (String, TaskStatus) -> Void
    @Binding var editing: UUID?
    @State private var collapsed: Set<TaskStatus> = []

    private var theme: Theme { settings.themeValue }

    static let statusW: CGFloat = 104, subjectW: CGFloat = 118, dueW: CGFloat = 84, progressW: CGFloat = 92

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach([TaskStatus.doing, .todo, .done]) { s in group(s) }
                }
                .padding(.bottom, 20)
            }
            .scrollIndicators(.never)
        }
    }

    private var header: some View {
        HStack(spacing: 0) {
            headerCell("textformat", "Name").frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 31)
            headerCell("circle.dashed", "Status").frame(width: Self.statusW, alignment: .leading)
            headerCell("tag", "Subject").frame(width: Self.subjectW, alignment: .leading)
            headerCell("calendar", "Due").frame(width: Self.dueW, alignment: .leading)
            headerCell("chart.bar", "Progress").frame(width: Self.progressW, alignment: .leading)
        }
        .padding(.vertical, 6)
        .overlay(alignment: .bottom) { Rectangle().fill(theme.lineC).frame(height: 1) }
    }

    private func headerCell(_ symbol: String, _ name: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: symbol).font(.system(size: 10))
            Text(name).font(ui(11.5))
        }
        .foregroundStyle(theme.inkDimC)
    }

    @ViewBuilder
    private func group(_ s: TaskStatus) -> some View {
        let items = store.tasks(s, matching: keep)
        let open = !collapsed.contains(s)
        Button {
            if open { collapsed.insert(s) } else { collapsed.remove(s) }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold))
                    .rotationEffect(.degrees(open ? 90 : 0))
                    .foregroundStyle(theme.inkDimC)
                    .frame(width: 12)
                Pill(text: s.title, color: theme.statusColor(s), theme: theme, dot: true)
                Text("\(items.count)").font(ui(12)).foregroundStyle(theme.inkDimC)
                Spacer()
                if s == .done && !items.isEmpty && open {
                    Button("Clear") { store.clearDone() }
                        .buttonStyle(GhostButtonStyle(theme: theme))
                        .font(ui(11.5)).foregroundStyle(theme.inkDimC)
                        .help("Remove all finished tasks")
                }
            }
            .padding(.top, 16).padding(.bottom, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .dropDestination(for: String.self) { ids, _ in
            for i in ids { if let id = UUID(uuidString: i) { store.setStatus(id, s) } }
            return true
        }

        if open {
            ForEach(items) { t in
                TaskRow(task: t) { editing = t.id }
                    .id("\(s)-\(t.id)")    // rows that change group must not reuse the old view
                    .draggable(t.id.uuidString)
            }
            NewRow(prompt: "New", theme: theme) { newTask($0, s) }
        }
    }
}

struct TaskRow: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    let task: TaskItem
    var open: () -> Void
    @State private var hover = false

    private var theme: Theme { settings.themeValue }

    var body: some View {
        let subject = store.subject(task.subjectID)
        let active = store.activeID == task.id
        HStack(spacing: 0) {
            HStack(spacing: 10) {
                DoneCircle(done: task.status == .done, theme: theme) {
                    store.setStatus(task.id, task.status == .done ? .todo : .done)
                }
                Text(task.title)
                    .font(ui(13.5, .medium))
                    .strikethrough(task.status == .done, color: theme.inkDimC)
                    .foregroundStyle(task.status == .done ? theme.inkDimC : theme.inkC)
                    .lineLimit(1)
                if active {
                    Text("ACTIVE").font(ui(9, .bold)).tracking(0.6)
                        .foregroundStyle(theme.isDark ? theme.borderC : .white)
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 3).fill(theme.accentC))
                        .help("Mochi is showing this one")
                }
                if !task.notes.isEmpty {
                    Image(systemName: "text.alignleft").font(.system(size: 10)).foregroundStyle(theme.inkDimC)
                }
                if store.isPlanned(task) {
                    Image(systemName: "sun.max.fill").font(.system(size: 10))
                        .foregroundStyle(Color(hex: theme.accents["yellow"] ?? theme.accent))
                        .help("On your Today list")
                }
                Spacer(minLength: 6)
                if hover && task.status != .done {
                    let planned = store.isPlanned(task)
                    Button { store.plan(task.id, !planned) } label: {
                        Image(systemName: planned ? "sun.max.fill" : "sun.max").font(.system(size: 11))
                    }
                    .buttonStyle(GhostButtonStyle(theme: theme))
                    .foregroundStyle(planned ? Color(hex: theme.accents["yellow"] ?? theme.accent) : theme.inkDimC)
                    .help(planned ? "Remove from Today" : "Add to Today")
                }
                if hover && task.status != .done && !active {
                    Button { store.activate(task.id) } label: {
                        Label("Work on", systemImage: "play.fill").font(ui(11))
                    }
                    .buttonStyle(GhostButtonStyle(theme: theme))
                    .foregroundStyle(theme.inkDimC)
                    .help("Make this the active task (Mochi shows it)")
                }
            }
            .padding(.leading, 12)
            .frame(maxWidth: .infinity, alignment: .leading)

            Group {
                Pill(text: task.status.title, color: theme.statusColor(task.status), theme: theme, dot: true)
                    .frame(width: TaskTable.statusW, alignment: .leading)
                Group {
                    if let s = subject { Pill(text: s.name, color: theme.subjectColor(s), theme: theme) }
                    else { Text("") }
                }
                .frame(width: TaskTable.subjectW, alignment: .leading)
                Group {
                    if let d = task.due {
                        Text(Due.label(d).capitalized)
                            .font(ui(12))
                            .foregroundStyle(dueColor(d))
                    } else { Text("") }
                }
                .frame(width: TaskTable.dueW, alignment: .leading)
                Group {
                    if let c = task.checklist {
                        HStack(spacing: 6) {
                            SlimBar(fraction: Double(c.done) / Double(c.total), color: theme.subjectColor(subject ?? Subject(name: "", color: "teal")), theme: theme)
                            Text("\(c.done)/\(c.total)").font(ui(11)).foregroundStyle(theme.inkDimC)
                        }
                        .padding(.trailing, 10)
                    } else if task.pomodoros > 0 {
                        Text("\(task.pomodoros) \u{d7} focus").font(ui(11)).foregroundStyle(theme.inkDimC)
                    } else { Text("") }
                }
                .frame(width: TaskTable.progressW, alignment: .leading)
            }
        }
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 4).fill(hover ? theme.hoverC : .clear))
        .overlay(alignment: .bottom) { Rectangle().fill(theme.lineC).frame(height: 1) }
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .onHover { hover = $0 }
        .contextMenu { TaskMenu(task: task, open: open) }
    }

    private func dueColor(_ d: Date) -> Color {
        guard task.status != .done else { return theme.inkDimC }
        switch Due.urgency(d) {
        case .overdue: return Color(hex: theme.focus)
        case .today: return Color(hex: theme.accents["yellow"] ?? theme.accent)
        default: return theme.inkDimC
        }
    }
}

/// Shared right-click menu for rows and cards.
struct TaskMenu: View {
    @EnvironmentObject var store: TaskStore
    let task: TaskItem
    var open: () -> Void

    var body: some View {
        let active = store.activeID == task.id
        if task.status != .done {
            Button(active ? "Stop Working on This" : "Work on This Now") { store.activate(active ? nil : task.id) }
            Button(store.isPlanned(task) ? "Remove from Today" : "Add to Today") { store.plan(task.id, !store.isPlanned(task)) }
            Divider()
        }
        ForEach(TaskStatus.allCases.filter { $0 != task.status }) { s in
            Button("Move to \(s.title)") { store.setStatus(task.id, s) }
        }
        Divider()
        Button("Open") { open() }
        Button("Delete") { store.delete(task.id) }
    }
}

/// "+ New" line that turns into an inline text field.
struct NewRow: View {
    var prompt: String
    var theme: Theme
    var add: (String) -> Void
    @State private var editing = false
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        Group {
            if editing {
                HStack(spacing: 10) {
                    Circle().strokeBorder(theme.inkDimC.opacity(0.5), lineWidth: 1.5).frame(width: 15, height: 15)
                    TextField("", text: $text, prompt: Text("Type a name, press return").foregroundStyle(theme.inkDimC))
                        .textFieldStyle(.plain)
                        .font(ui(13.5))
                        .focused($focused)
                        .onSubmit {
                            let s = text.trimmingCharacters(in: .whitespaces)
                            if !s.isEmpty { add(s) }
                            text = ""
                            focused = true
                        }
                        .onExitCommand { editing = false; text = "" }
                        .onChange(of: focused) { _, f in if !f && text.isEmpty { editing = false } }
                }
                .padding(.leading, 12).padding(.vertical, 7)
                .onAppear { focused = true }
            } else {
                Button { editing = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus").font(.system(size: 11))
                        Text(prompt).font(ui(13))
                        Spacer()
                    }
                    .foregroundStyle(theme.inkDimC)
                    .padding(.leading, 6).padding(.vertical, 2)
                }
                .buttonStyle(GhostButtonStyle(theme: theme))
            }
        }
    }
}

// MARK: - board view

struct TaskBoard: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    var keep: (TaskItem) -> Bool
    var newTask: (String, TaskStatus) -> Void
    @Binding var editing: UUID?

    private var theme: Theme { settings.themeValue }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ForEach(TaskStatus.allCases) { s in column(s) }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func column(_ status: TaskStatus) -> some View {
        let items = store.tasks(status, matching: keep)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Pill(text: status.title, color: theme.statusColor(status), theme: theme, dot: true)
                Text("\(items.count)").font(ui(12)).foregroundStyle(theme.inkDimC)
                Spacer()
                if status == .done && !items.isEmpty {
                    Button("Clear") { store.clearDone() }
                        .buttonStyle(GhostButtonStyle(theme: theme))
                        .font(ui(11.5)).foregroundStyle(theme.inkDimC)
                }
            }
            ScrollView {
                LazyVStack(spacing: 7) {
                    ForEach(items) { t in
                        TaskCard(task: t) { editing = t.id }
                            .id("\(t.status)-\(t.id)")
                            .draggable(t.id.uuidString)
                    }
                    NewRow(prompt: "New", theme: theme) { newTask($0, status) }
                }
                .padding(.bottom, 10)
                .padding(.horizontal, 1)
            }
            .scrollIndicators(.never)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(RoundedRectangle(cornerRadius: 8).fill(theme.statusColor(status).opacity(theme.isDark ? 0.06 : 0.07)))
        .dropDestination(for: String.self) { ids, _ in
            for s in ids { if let id = UUID(uuidString: s) { store.setStatus(id, status) } }
            return true
        }
    }
}

struct TaskCard: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    let task: TaskItem
    var open: () -> Void
    @State private var hover = false

    private var theme: Theme { settings.themeValue }

    var body: some View {
        let subject = store.subject(task.subjectID)
        let active = store.activeID == task.id
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                DoneCircle(done: task.status == .done, theme: theme) {
                    store.setStatus(task.id, task.status == .done ? .todo : .done)
                }
                .padding(.top, 1)
                Text(task.title)
                    .font(ui(13.5, .medium))
                    .strikethrough(task.status == .done, color: theme.inkDimC)
                    .foregroundStyle(task.status == .done ? theme.inkDimC : theme.inkC)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let c = task.checklist, task.status != .done {
                HStack(spacing: 6) {
                    SlimBar(fraction: Double(c.done) / Double(c.total), color: theme.subjectColor(subject ?? Subject(name: "", color: "teal")), theme: theme)
                    Text("\(c.done)/\(c.total)").font(ui(11)).foregroundStyle(theme.inkDimC)
                }
                .padding(.leading, 23)
            }
            if subject != nil || task.due != nil || active || task.pomodoros > 0 || store.isPlanned(task) {
                FlowRow(spacing: 5) {
                    if active { Pill(text: "Active", color: theme.accentC, theme: theme) }
                    if store.isPlanned(task) {
                        Image(systemName: "sun.max.fill").font(.system(size: 10))
                            .foregroundStyle(Color(hex: theme.accents["yellow"] ?? theme.accent))
                            .padding(.vertical, 3)
                            .help("On your Today list")
                    }
                    if let s = subject { Pill(text: s.name, color: theme.subjectColor(s), theme: theme) }
                    if let d = task.due, task.status != .done {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar").font(.system(size: 9))
                            Text(Due.label(d).capitalized).font(ui(11))
                        }
                        .foregroundStyle(Due.urgency(d) == .overdue ? Color(hex: theme.focus)
                                         : Due.urgency(d) == .today ? Color(hex: theme.accents["yellow"] ?? theme.accent)
                                         : theme.inkDimC)
                        .padding(.vertical, 2.5)
                    }
                    if task.pomodoros > 0 {
                        Text("\(task.pomodoros) \u{d7} focus").font(ui(11)).foregroundStyle(theme.inkDimC).padding(.vertical, 2.5)
                    }
                }
                .padding(.leading, 23)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 6).fill(hover ? theme.panel2C : theme.panelC))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(active ? theme.accentC.opacity(0.8) : theme.lineC, lineWidth: 1))
        .shadow(color: .black.opacity(theme.isDark ? 0.25 : 0.06), radius: 2, y: 1)
        .overlay(alignment: .topTrailing) {
            if hover && task.status != .done && !active {
                Button { store.activate(task.id) } label: {
                    Image(systemName: "play.fill").font(.system(size: 9)).foregroundStyle(theme.inkDimC)
                }
                .buttonStyle(GhostButtonStyle(theme: theme))
                .help("Make this the active task (Mochi shows it)")
                .padding(4)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .onHover { hover = $0 }
        .contextMenu { TaskMenu(task: task, open: open) }
    }
}

// MARK: - task page (detail)

struct TaskDetailView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    let taskID: UUID
    var close: () -> Void
    @State private var t = TaskItem(title: "")
    @State private var loaded = false

    private var theme: Theme { settings.themeValue }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // top bar
            HStack(spacing: 8) {
                if let s = store.subject(t.subjectID) {
                    RoundedRectangle(cornerRadius: 2).fill(theme.subjectColor(s)).frame(width: 8, height: 8)
                    Text(s.name).font(ui(12)).foregroundStyle(theme.inkDimC)
                    Text("/").font(ui(12)).foregroundStyle(theme.inkDimC.opacity(0.6))
                }
                Text(t.title.isEmpty ? "Untitled" : t.title).font(ui(12)).foregroundStyle(theme.inkDimC).lineLimit(1)
                Spacer()
                Button { store.delete(taskID); close() } label: { Image(systemName: "trash").font(.system(size: 12)) }
                    .buttonStyle(GhostButtonStyle(theme: theme)).foregroundStyle(theme.inkDimC)
                    .help("Delete task")
                Button { save(); close() } label: { Image(systemName: "xmark").font(.system(size: 12, weight: .semibold)) }
                    .buttonStyle(GhostButtonStyle(theme: theme)).foregroundStyle(theme.inkDimC)
                    .keyboardShortcut(.cancelAction)
                    .help("Close (esc)")
            }
            .padding(.horizontal, 18).padding(.vertical, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    TextField("", text: $t.title, prompt: Text("Untitled").foregroundStyle(theme.inkDimC.opacity(0.6)), axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(ui(30, .bold))
                        .lineLimit(1...3)
                        .padding(.bottom, 18)

                    VStack(alignment: .leading, spacing: 2) {
                        property("circle.dashed", "Status") {
                            OptionPicker(theme: theme, options: TaskStatus.allCases.map { s in
                                .init(title: s.title, color: theme.statusColor(s), selected: t.status == s) { t.status = s }
                            }) {
                                Pill(text: t.status.title, color: theme.statusColor(t.status), theme: theme, dot: true)
                            }
                        }
                        property("tag", "Subject") {
                            OptionPicker(theme: theme, options:
                                [.init(title: "None", color: nil, selected: t.subjectID == nil) { t.subjectID = nil }]
                                + store.subjects.map { s in
                                    .init(title: s.name, color: theme.subjectColor(s), selected: t.subjectID == s.id) { t.subjectID = s.id }
                                }
                            ) {
                                if let s = store.subject(t.subjectID) {
                                    Pill(text: s.name, color: theme.subjectColor(s), theme: theme)
                                } else {
                                    Text("Empty").font(ui(13)).foregroundStyle(theme.inkDimC.opacity(0.7))
                                }
                            }
                        }
                        property("calendar", "Due") {
                            HStack(spacing: 8) {
                                if t.due != nil {
                                    DatePicker("", selection: Binding(get: { t.due ?? Date() }, set: { t.due = $0 }),
                                               displayedComponents: .date)
                                        .labelsHidden().datePickerStyle(.field).fixedSize()
                                    Button("Clear") { t.due = nil }
                                        .buttonStyle(GhostButtonStyle(theme: theme)).font(ui(12)).foregroundStyle(theme.inkDimC)
                                } else {
                                    ForEach([("Today", 0), ("Tomorrow", 1), ("Next week", 7)], id: \.0) { name, days in
                                        Button(name) {
                                            t.due = Calendar.current.date(byAdding: .day, value: days,
                                                                          to: Calendar.current.startOfDay(for: Date()))
                                        }
                                        .buttonStyle(GhostButtonStyle(theme: theme)).font(ui(12)).foregroundStyle(theme.inkDimC)
                                    }
                                    Button("Pick\u{2026}") { t.due = Calendar.current.startOfDay(for: Date()) }
                                        .buttonStyle(GhostButtonStyle(theme: theme)).font(ui(12)).foregroundStyle(theme.inkDimC)
                                }
                            }
                        }
                        if let c = t.checklist {
                            property("checklist", "Checklist") {
                                HStack(spacing: 8) {
                                    SlimBar(fraction: Double(c.done) / Double(c.total), color: Color(hex: theme.short), theme: theme, height: 5)
                                        .frame(width: 160)
                                    Text("\(c.done)/\(c.total)").font(ui(12)).foregroundStyle(theme.inkDimC)
                                }
                            }
                        }
                        if t.status != .done {
                            property("sun.max", "Today") {
                                let planned = t.planned.map { TaskStore.day($0) <= TaskStore.today } ?? false
                                Button {
                                    t.planned = planned ? nil : TaskStore.today
                                } label: {
                                    Text(planned ? "On your Today list" : "Add to Today")
                                        .font(ui(13))
                                        .foregroundStyle(planned ? Color(hex: theme.accents["yellow"] ?? theme.accent) : theme.inkDimC)
                                }
                                .buttonStyle(GhostButtonStyle(theme: theme))
                                .padding(.leading, -6)
                            }
                        }
                        property("timer", "Focus") {
                            Text(t.pomodoros == 0 ? "Empty"
                                 : "\(t.pomodoros) block\(t.pomodoros == 1 ? "" : "s") \u{b7} \(t.focusMinutes) min")
                                .font(ui(13)).foregroundStyle(t.pomodoros == 0 ? theme.inkDimC.opacity(0.7) : theme.inkC)
                        }
                        if t.status != .done {
                            property("play.circle", "Active") {
                                let active = store.activeID == taskID
                                Button {
                                    save()
                                    store.activate(active ? nil : taskID)
                                    t = store.task(taskID) ?? t
                                } label: {
                                    Text(active ? "Mochi is showing this" : "Work on this now")
                                        .font(ui(13)).foregroundStyle(active ? theme.accentC : theme.inkDimC)
                                }
                                .buttonStyle(GhostButtonStyle(theme: theme))
                                .padding(.leading, -6)
                            }
                        }
                    }

                    Rectangle().fill(theme.lineC).frame(height: 1).padding(.vertical, 16)

                    ZStack(alignment: .topLeading) {
                        if t.notes.isEmpty {
                            Text("Write anything\u{2026} start a line with [ ] to make a checklist, [x] when it\u{2019}s done.")
                                .font(ui(14)).foregroundStyle(theme.inkDimC.opacity(0.7))
                                .padding(.leading, 5).padding(.top, 1)
                                .allowsHitTesting(false)
                        }
                        TextEditor(text: $t.notes)
                            .font(ui(14))
                            .lineSpacing(3)
                            .scrollContentBackground(.hidden)
                            .scrollDisabled(true)
                            .frame(minHeight: 220)
                    }
                }
                .padding(.horizontal, 44).padding(.bottom, 30)
            }
        }
        .frame(width: 680, height: 620)
        .background(theme.bgC)
        .foregroundStyle(theme.inkC)
        .preferredColorScheme(theme.isDark ? .dark : .light)
        .onAppear {
            if let found = store.task(taskID) { t = found }
            loaded = true
        }
        .onChange(of: t) { _, _ in if loaded { save() } }
    }

    private func save() {
        guard store.task(taskID) != nil else { return }
        var n = t
        if n.title.trimmingCharacters(in: .whitespaces).isEmpty { n.title = "Untitled" }
        store.update(n)
    }

    private func property<C: View>(_ symbol: String, _ name: String, @ViewBuilder _ content: () -> C) -> some View {
        HStack(alignment: .center, spacing: 0) {
            HStack(spacing: 7) {
                Image(systemName: symbol).font(.system(size: 12)).frame(width: 16)
                Text(name).font(ui(13))
            }
            .foregroundStyle(theme.inkDimC)
            .frame(width: 140, alignment: .leading)
            content()
            Spacer(minLength: 0)
        }
        .frame(minHeight: 32)
    }
}

/// Lays chips out left to right, wrapping onto new lines.
struct FlowRow: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            x += s.width + spacing
            maxX = max(maxX, x - spacing)
            rowH = max(rowH, s.height)
        }
        return CGSize(width: min(maxX, width), height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > bounds.minX && x + s.width > bounds.maxX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}

// MARK: - active task picker (timer page)

struct ActiveTaskPicker: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    @State private var open = false
    @State private var draft = ""
    @FocusState private var focused: Bool

    private var theme: Theme { settings.themeValue }

    var body: some View {
        Button { open.toggle() } label: {
            HStack(spacing: 8) {
                if let t = store.active {
                    let s = store.subject(t.subjectID)
                    Circle().fill(theme.subjectColor(s)).frame(width: 7, height: 7)
                    Text(t.title).font(ui(13, .medium)).lineLimit(1)
                    if let s { Pill(text: s.name, color: theme.subjectColor(s), theme: theme) }
                } else {
                    Text("Pick a task\u{2026}").font(ui(13)).foregroundStyle(theme.inkDimC)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(theme.inkDimC)
            }
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 7).fill(theme.hoverC))
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(open ? theme.accentC.opacity(0.7) : theme.lineC, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $open, arrowEdge: .bottom) { list }
    }

    private var list: some View {
        let doing = store.tasks(.doing)
        let todo = store.tasks(.todo)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "plus").font(.system(size: 11, weight: .semibold)).foregroundStyle(theme.accentC)
                TextField("", text: $draft, prompt: Text("New task, start it now").foregroundStyle(theme.inkDimC))
                    .textFieldStyle(.plain).font(ui(13))
                    .focused($focused)
                    .onSubmit {
                        let s = draft.trimmingCharacters(in: .whitespaces)
                        guard !s.isEmpty else { return }
                        let t = store.addTask(s, status: .doing)
                        store.activate(t.id)
                        draft = ""; open = false
                    }
            }
            .padding(.horizontal, 9).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 6).fill(theme.hoverC))

            ScrollView {
                VStack(alignment: .leading, spacing: 1) {
                    if !doing.isEmpty { section("Working on", doing) }
                    if !todo.isEmpty { section("To do", todo) }
                    if doing.isEmpty && todo.isEmpty {
                        Text("No open tasks yet").font(ui(12)).foregroundStyle(theme.inkDimC).padding(8)
                    }
                }
            }
            .frame(maxHeight: 300)

            if store.activeID != nil {
                Button { store.activate(nil); open = false } label: {
                    Label("Stop working on this", systemImage: "stop.circle").font(ui(12)).foregroundStyle(theme.inkDimC)
                }
                .buttonStyle(GhostButtonStyle(theme: theme))
            }
        }
        .padding(8)
        .frame(width: 340)
        .background(theme.panelC)
        .foregroundStyle(theme.inkC)
    }

    private func section(_ name: String, _ items: [TaskItem]) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name).font(ui(11, .semibold)).foregroundStyle(theme.inkDimC)
                .padding(.horizontal, 6).padding(.top, 6).padding(.bottom, 2)
            ForEach(items) { t in
                let on = store.activeID == t.id
                Button { store.activate(t.id); open = false } label: {
                    HStack(spacing: 8) {
                        Circle().fill(theme.subjectColor(store.subject(t.subjectID))).frame(width: 7, height: 7)
                        Text(t.title).font(ui(13, on ? .semibold : .regular)).lineLimit(1)
                        Spacer(minLength: 4)
                        if let d = t.due {
                            Text(Due.label(d).capitalized).font(ui(11))
                                .foregroundStyle(Due.urgency(d) == .overdue ? Color(hex: theme.focus) : theme.inkDimC)
                        }
                        if on { Image(systemName: "checkmark").font(.system(size: 10, weight: .semibold)).foregroundStyle(theme.inkDimC) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(GhostButtonStyle(theme: theme))
            }
        }
    }
}
