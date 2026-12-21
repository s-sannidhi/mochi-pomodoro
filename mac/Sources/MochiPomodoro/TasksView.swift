import SwiftUI

/// Which tasks the board shows.
enum TaskFilter: Hashable {
    case all, dueSoon, unsorted
    case subject(UUID)
}

extension Theme {
    func subjectColor(_ s: Subject?) -> Color {
        guard let s else { return inkDimC }
        return Color(hex: accents[s.color] ?? accent)
    }
    static let subjectColors = ["blue", "mauve", "pink", "red", "peach", "yellow", "green", "teal"]
}

// MARK: - page

struct TasksPage: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    @State private var filter: TaskFilter = .all
    @State private var editing: UUID?

    private var theme: Theme { settings.themeValue }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            SubjectSidebar(filter: $filter)
                .frame(width: 196)
            Board(filter: filter, editing: $editing)
        }
        .sheet(item: Binding(get: { editing.map(EditID.init) }, set: { editing = $0?.id })) { e in
            TaskDetailView(taskID: e.id) { editing = nil }
                .environmentObject(settings)
                .environmentObject(store)
        }
        .onChange(of: store.subjects) { _, subs in
            if case .subject(let id) = filter, !subs.contains(where: { $0.id == id }) { filter = .all }
        }
    }

    private struct EditID: Identifiable { let id: UUID }
}

// MARK: - sidebar

struct SubjectSidebar: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    @Binding var filter: TaskFilter
    @State private var adding = false
    @State private var newName = ""
    @State private var renaming: UUID?
    @State private var renameText = ""
    @FocusState private var fieldFocused: Bool

    private var theme: Theme { settings.themeValue }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            label("Views")
            row(.all, "All tasks", count: open { _ in true }, swatch: theme.inkC)
            row(.dueSoon, "Due soon", count: open(isDueSoon), swatch: Color(hex: theme.focus))
            if store.tasks.contains(where: { $0.subjectID == nil }) && !store.subjects.isEmpty {
                row(.unsorted, "No subject", count: open { $0.subjectID == nil }, swatch: theme.inkDimC)
            }

            label("Subjects").padding(.top, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(store.subjects) { s in
                        if renaming == s.id {
                            nameField($renameText) { commitRename(s) }
                        } else {
                            row(.subject(s.id), s.name, count: open { $0.subjectID == s.id }, swatch: theme.subjectColor(s),
                                progress: store.progress { $0.subjectID == s.id })
                                .contextMenu { subjectMenu(s) }
                        }
                    }
                    if adding {
                        nameField($newName) { commitAdd() }
                    } else {
                        Button {
                            adding = true; newName = ""; fieldFocused = true
                        } label: {
                            Text("+ new subject").font(monoFont(11)).foregroundStyle(theme.inkDimC)
                                .padding(.horizontal, 8).padding(.vertical, 6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollIndicators(.never)
            Spacer(minLength: 0)
            if store.subjects.isEmpty {
                Text("subjects group your tasks: a class, a project, \u{201c}chores\u{201d}\u{2026}")
                    .font(monoFont(9)).foregroundStyle(theme.inkDimC)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(8)
            }
        }
        .padding(10)
        .frame(maxHeight: .infinity, alignment: .top)
        .pixelBox(theme.panelC, theme.borderC, drop: 5)
    }

    private func isDueSoon(_ t: TaskItem) -> Bool {
        guard let d = t.due else { return false }
        return Due.urgency(d) != .later
    }

    private func open(_ keep: (TaskItem) -> Bool) -> Int {
        store.tasks.filter { $0.status != .done && keep($0) }.count
    }

    private func label(_ s: String) -> some View {
        Text(s.uppercased()).font(monoFont(9, .bold)).tracking(1.6).foregroundStyle(theme.inkDimC)
            .padding(.horizontal, 8).padding(.bottom, 2)
    }

    private func row(_ f: TaskFilter, _ title: String, count: Int, swatch: Color,
                     progress: (done: Int, total: Int)? = nil) -> some View {
        let on = filter == f
        return Button { filter = f } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Rectangle().fill(swatch).frame(width: 10, height: 10)
                        .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 1.5))
                    Text(title).font(monoFont(11, on ? .bold : .regular)).lineLimit(1)
                    Spacer(minLength: 4)
                    if let p = progress, p.total > 0 {
                        Text("\(p.done)/\(p.total)").font(monoFont(9)).foregroundStyle(on ? theme.inkC : theme.inkDimC)
                    } else if count > 0 {
                        Text("\(count)").font(monoFont(10)).foregroundStyle(on ? theme.inkC : theme.inkDimC)
                    }
                }
                if let p = progress, p.total > 0 {
                    PixelBar(fraction: Double(p.done) / Double(p.total), fill: swatch, theme: theme, cells: 14, height: 4)
                        .padding(.leading, 18)
                }
            }
            .padding(.horizontal, 8).padding(.vertical, 7)
            .background(on ? theme.panel2C : Color.clear)
            .overlay(Rectangle().strokeBorder(on ? theme.borderC : .clear, lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func nameField(_ text: Binding<String>, commit: @escaping () -> Void) -> some View {
        TextField("", text: text, prompt: Text("subject name").foregroundStyle(theme.inkDimC))
            .textFieldStyle(.plain)
            .font(monoFont(11))
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(theme.bg2C)
            .overlay(Rectangle().strokeBorder(theme.accentC, lineWidth: 2))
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
                    Text((s.color == c ? "\u{2713} " : "   ") + c)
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
        filter = .subject(s.id)
    }

    private func commitRename(_ s: Subject) {
        let name = renameText.trimmingCharacters(in: .whitespaces)
        renaming = nil
        guard !name.isEmpty else { return }
        var n = s; n.name = name
        store.updateSubject(n)
    }
}

// MARK: - board

struct Board: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    var filter: TaskFilter
    @Binding var editing: UUID?
    @State private var draft = ""
    @FocusState private var addFocused: Bool

    private var theme: Theme { settings.themeValue }

    private var title: String {
        switch filter {
        case .all: return "All tasks"
        case .dueSoon: return "Due soon"
        case .unsorted: return "No subject"
        case .subject(let id): return store.subject(id)?.name ?? "Tasks"
        }
    }

    private func keep(_ t: TaskItem) -> Bool {
        switch filter {
        case .all: return true
        case .dueSoon: return t.due.map { Due.urgency($0) != .later } ?? false
        case .unsorted: return t.subjectID == nil
        case .subject(let id): return t.subjectID == id
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                if case .subject(let id) = filter {
                    Rectangle().fill(theme.subjectColor(store.subject(id))).frame(width: 12, height: 12)
                        .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
                }
                Text(title.uppercased()).font(monoFont(13, .bold)).tracking(2).lineLimit(1)
                Spacer()
                let p = store.progress(keep)
                if p.total > 0 {
                    Text(p.done == p.total ? "ALL DONE!" : "\(p.done)/\(p.total) DONE")
                        .font(monoFont(10, .bold)).tracking(1.2)
                        .foregroundStyle(p.done == p.total ? Color(hex: theme.short) : theme.inkDimC)
                    PixelBar(fraction: Double(p.done) / Double(p.total), fill: Color(hex: theme.short), theme: theme,
                             cells: 20, height: 9)
                        .frame(width: 200)
                }
            }
            addField
            HStack(alignment: .top, spacing: 10) {
                ForEach(TaskStatus.allCases) { s in column(s) }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private var addField: some View {
        HStack(spacing: 8) {
            Text("+").font(monoFont(14, .bold)).foregroundStyle(theme.accentC)
            TextField("", text: $draft, prompt: Text(addPrompt).foregroundStyle(theme.inkDimC))
                .textFieldStyle(.plain)
                .font(monoFont(12))
                .focused($addFocused)
                .onSubmit(add)
        }
        .padding(.horizontal, 10).padding(.vertical, 9)
        .background(theme.bg2C)
        .overlay(Rectangle().strokeBorder(addFocused ? theme.accentC : theme.borderC, lineWidth: 2))
    }

    private var addPrompt: String {
        if case .subject(let id) = filter, let s = store.subject(id) { return "add a task to \(s.name.lowercased())\u{2026}" }
        return "add a task and press return\u{2026}"
    }

    private func add() {
        let t = draft.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        var subject: UUID? = nil
        var due: Date? = nil
        if case .subject(let id) = filter { subject = id }
        if filter == .dueSoon { due = Calendar.current.startOfDay(for: Date()) }
        store.addTask(t, subject: subject, due: due)
        draft = ""
        addFocused = true
    }

    private func column(_ status: TaskStatus) -> some View {
        let items = store.tasks(status, matching: keep)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(status.title.uppercased()).font(monoFont(10, .bold)).tracking(1.4)
                    .foregroundStyle(statusColor(status))
                Text("\(items.count)").font(monoFont(10)).foregroundStyle(theme.inkDimC)
                Spacer()
                if status == .done && !items.isEmpty {
                    Button("clear") { store.clearDone() }
                        .buttonStyle(.plain).font(monoFont(9)).foregroundStyle(theme.inkDimC)
                        .help("Remove all finished tasks")
                }
            }
            .padding(.horizontal, 4)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(items) { t in
                        TaskCard(task: t) { editing = t.id }
                            .draggable(t.id.uuidString)
                    }
                    if items.isEmpty {
                        Text(emptyText(status)).font(monoFont(10)).foregroundStyle(theme.inkDimC.opacity(0.8))
                            .frame(maxWidth: .infinity).padding(.vertical, 18)
                    }
                }
                .padding(.bottom, 8)
                .padding(.horizontal, 2)
            }
            .scrollIndicators(.never)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(theme.bg2C)
        .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
        .dropDestination(for: String.self) { ids, _ in
            for s in ids { if let id = UUID(uuidString: s) { store.setStatus(id, status) } }
            return true
        }
    }

    private func statusColor(_ s: TaskStatus) -> Color {
        switch s {
        case .todo: return theme.inkC
        case .doing: return Color(hex: theme.focus)
        case .done: return Color(hex: theme.short)
        }
    }

    private func emptyText(_ s: TaskStatus) -> String {
        switch s {
        case .todo: return "nothing queued"
        case .doing: return "drag a task here"
        case .done: return "nothing yet"
        }
    }
}

// MARK: - card

struct TaskCard: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var store: TaskStore
    let task: TaskItem
    var open: () -> Void
    @State private var hover = false

    private var theme: Theme { settings.themeValue }
    private var isActive: Bool { store.activeID == task.id }

    var body: some View {
        let subject = store.subject(task.subjectID)
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .top, spacing: 6) {
                Button {
                    store.setStatus(task.id, task.status == .done ? .todo : .done)
                } label: {
                    Rectangle().fill(task.status == .done ? Color(hex: theme.short) : theme.panelC)
                        .frame(width: 13, height: 13)
                        .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
                        .overlay(task.status == .done ? Text("\u{2713}").font(monoFont(9, .bold)).foregroundStyle(theme.borderC) : nil)
                        .padding(.top, 1)
                }
                .buttonStyle(.plain)
                .help(task.status == .done ? "Mark not done" : "Mark done")

                Text(task.title)
                    .font(monoFont(12, .medium))
                    .strikethrough(task.status == .done, color: theme.inkDimC)
                    .foregroundStyle(task.status == .done ? theme.inkDimC : theme.inkC)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let c = task.checklist, task.status != .done {
                HStack(spacing: 6) {
                    PixelBar(fraction: Double(c.done) / Double(c.total), fill: theme.subjectColor(subject ?? Subject(name: "", color: "teal")),
                             theme: theme, cells: 10, height: 5)
                    Text("\(c.done)/\(c.total)").font(monoFont(9)).foregroundStyle(theme.inkDimC)
                }
                .padding(.leading, 19)
            }
            if subject != nil || task.due != nil || task.pomodoros > 0 || !task.notes.isEmpty || isActive {
                FlowRow(spacing: 6) {
                    if isActive {
                        chip("\u{25b6} active", fill: theme.accentC, ink: theme.borderC)
                    }
                    if let s = subject {
                        chip(s.name.lowercased(), fill: theme.subjectColor(s).opacity(0.25), ink: theme.inkC, swatch: theme.subjectColor(s))
                    }
                    if let d = task.due, task.status != .done {
                        dueChip(d)
                    }
                    if task.pomodoros > 0 {
                        chip("\u{25cf}\u{d7}\(task.pomodoros)", fill: .clear, ink: theme.inkDimC)
                            .help("\(task.pomodoros) focus blocks, \(task.focusMinutes) min")
                    }
                    if !task.notes.isEmpty {
                        chip("\u{2261}", fill: .clear, ink: theme.inkDimC).help("Has notes")
                    }
                }
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(hover ? theme.panel2C : theme.panelC)
        .overlay(Rectangle().strokeBorder(isActive ? theme.accentC : theme.borderC, lineWidth: 2))
        .background(Rectangle().fill(theme.borderC).offset(y: 3))
        .overlay(alignment: .topTrailing) {
            if hover && task.status != .done && !isActive {
                Button { store.activate(task.id) } label: {
                    Text("\u{25b6}").font(monoFont(9, .bold)).foregroundStyle(theme.borderC)
                        .frame(width: 20, height: 18)
                        .background(theme.accentC)
                        .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
                }
                .buttonStyle(.plain)
                .help("Work on this now (the pet will show it)")
                .padding(5)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .onHover { hover = $0 }
        .contextMenu {
            if task.status != .done {
                Button(isActive ? "Stop Working on This" : "Work on This Now") {
                    store.activate(isActive ? nil : task.id)
                }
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

    private func dueChip(_ d: Date) -> some View {
        let u = Due.urgency(d)
        let ink: Color
        let fill: Color
        switch u {
        case .overdue: fill = Color(hex: theme.focus); ink = theme.borderC
        case .today: fill = Color(hex: theme.accents["yellow"] ?? theme.accent); ink = theme.borderC
        case .soon: fill = .clear; ink = theme.inkC
        case .later: fill = .clear; ink = theme.inkDimC
        }
        return chip("due " + Due.label(d), fill: fill, ink: ink)
    }

    private func chip(_ s: String, fill: Color, ink: Color, swatch: Color? = nil) -> some View {
        HStack(spacing: 4) {
            if let swatch { Rectangle().fill(swatch).frame(width: 6, height: 6) }
            Text(s).font(monoFont(9)).lineLimit(1)
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 5).padding(.vertical, 2)
        .background(fill)
        .overlay(Rectangle().strokeBorder(theme.borderC.opacity(0.6), lineWidth: 1))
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
        VStack(alignment: .leading, spacing: 16) {
            TextField("", text: $t.title, prompt: Text("untitled").foregroundStyle(theme.inkDimC), axis: .vertical)
                .textFieldStyle(.plain)
                .font(monoFont(20, .bold))
                .lineLimit(1...3)

            VStack(alignment: .leading, spacing: 10) {
                property("Status") {
                    HStack(spacing: 6) {
                        ForEach(TaskStatus.allCases) { s in
                            let on = t.status == s
                            Button(s.title) { t.status = s }
                                .buttonStyle(PixelButtonStyle(fill: on ? theme.accentC : theme.panel2C,
                                                              ink: on ? theme.borderC : theme.inkC,
                                                              border: theme.borderC, bold: on, padH: 10, padV: 6))
                        }
                    }
                }
                property("Subject") {
                    Menu {
                        Button("None") { t.subjectID = nil }
                        if !store.subjects.isEmpty { Divider() }
                        ForEach(store.subjects) { s in
                            Button(s.name) { t.subjectID = s.id }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Rectangle().fill(theme.subjectColor(store.subject(t.subjectID))).frame(width: 10, height: 10)
                            Text(store.subject(t.subjectID)?.name ?? "none").font(monoFont(11))
                        }
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
                property("Due") {
                    HStack(spacing: 10) {
                        if t.due != nil {
                            DatePicker("", selection: Binding(get: { t.due ?? Date() }, set: { t.due = $0 }),
                                       displayedComponents: .date)
                                .labelsHidden()
                                .datePickerStyle(.field)
                                .fixedSize()
                            Button("clear") { t.due = nil }
                                .buttonStyle(.plain).font(monoFont(10)).foregroundStyle(theme.inkDimC)
                        } else {
                            ForEach([("today", 0), ("tomorrow", 1), ("next week", 7)], id: \.0) { name, days in
                                Button(name) {
                                    t.due = Calendar.current.date(byAdding: .day, value: days,
                                                                  to: Calendar.current.startOfDay(for: Date()))
                                }
                                .buttonStyle(PixelButtonStyle(fill: theme.panel2C, ink: theme.inkC, border: theme.borderC, padH: 8, padV: 5))
                            }
                            Button("pick\u{2026}") { t.due = Calendar.current.startOfDay(for: Date()) }
                                .buttonStyle(.plain).font(monoFont(10)).foregroundStyle(theme.inkDimC)
                        }
                    }
                }
                if let c = t.checklist {
                    property("Checklist") {
                        HStack(spacing: 8) {
                            PixelBar(fraction: Double(c.done) / Double(c.total), fill: Color(hex: theme.short),
                                     theme: theme, cells: 16, height: 7)
                                .frame(width: 180)
                            Text("\(c.done)/\(c.total)").font(monoFont(11)).foregroundStyle(theme.inkDimC)
                        }
                    }
                }
                property("Focus") {
                    Text(t.pomodoros == 0 ? "no focus blocks yet"
                         : "\(t.pomodoros) block\(t.pomodoros == 1 ? "" : "s") \u{b7} \(t.focusMinutes) min")
                        .font(monoFont(11)).foregroundStyle(theme.inkDimC)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("NOTES").font(monoFont(9, .bold)).tracking(1.6).foregroundStyle(theme.inkDimC)
                ZStack(alignment: .topLeading) {
                    if t.notes.isEmpty {
                        Text("anything: links, steps\u{2026}\nstart lines with [ ] for a checklist, [x] when done")
                            .font(monoFont(12)).foregroundStyle(theme.inkDimC.opacity(0.8))
                            .padding(.horizontal, 5).padding(.vertical, 8)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $t.notes)
                        .font(monoFont(12))
                        .scrollContentBackground(.hidden)
                        .padding(.vertical, 6)
                }
                .padding(.horizontal, 6)
                .frame(maxHeight: .infinity)
                .background(theme.bg2C)
                .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
            }

            HStack(spacing: 10) {
                Button("Delete") { store.delete(taskID); close() }
                    .buttonStyle(PixelButtonStyle(fill: theme.panel2C, ink: Color(hex: theme.focus), border: theme.borderC))
                Spacer()
                if t.status != .done {
                    let active = store.activeID == taskID
                    Button(active ? "Working on it" : "Work on this") {
                        save()
                        store.activate(active ? nil : taskID)
                        t = store.task(taskID) ?? t
                    }
                    .buttonStyle(PixelButtonStyle(fill: active ? theme.accentC : theme.panel2C,
                                                  ink: active ? theme.borderC : theme.inkC, border: theme.borderC))
                }
                Button("Done") { save(); close() }
                    .buttonStyle(PixelButtonStyle(fill: theme.accentC, ink: theme.borderC, border: theme.borderC, bold: true))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 560, height: 560)
        .background(theme.panelC)
        .foregroundStyle(theme.inkC)
        .preferredColorScheme(theme.isDark ? .dark : .light)
        .onAppear {
            if let found = store.task(taskID) { t = found }
            loaded = true
        }
        .onChange(of: t) { _, _ in if loaded { save() } }
        .onExitCommand { save(); close() }
    }

    private func save() {
        guard store.task(taskID) != nil else { return }
        var n = t
        if n.title.trimmingCharacters(in: .whitespaces).isEmpty { n.title = "untitled" }
        store.update(n)
    }

    private func property<C: View>(_ name: String, @ViewBuilder _ content: () -> C) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Text(name.uppercased()).font(monoFont(9, .bold)).tracking(1.4).foregroundStyle(theme.inkDimC)
                .frame(width: 64, alignment: .leading)
            content()
            Spacer(minLength: 0)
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
                    Rectangle().fill(theme.subjectColor(store.subject(t.subjectID))).frame(width: 8, height: 8)
                    Text(t.title).font(monoFont(12)).lineLimit(1)
                    if let s = store.subject(t.subjectID) {
                        Text(s.name.lowercased()).font(monoFont(10)).foregroundStyle(theme.inkDimC).lineLimit(1)
                    }
                } else {
                    Text("pick a task\u{2026}").font(monoFont(12)).foregroundStyle(theme.inkDimC)
                }
                Spacer(minLength: 4)
                Text("\u{25be}").font(monoFont(11)).foregroundStyle(theme.inkDimC)
            }
            .padding(.horizontal, 10).padding(.vertical, 8)
            .background(theme.bg2C)
            .overlay(Rectangle().strokeBorder(open ? theme.accentC : theme.borderC, lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $open, arrowEdge: .bottom) { list }
    }

    private var list: some View {
        let doing = store.tasks(.doing)
        let todo = store.tasks(.todo)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("+").font(monoFont(13, .bold)).foregroundStyle(theme.accentC)
                TextField("", text: $draft, prompt: Text("new task, starts now").foregroundStyle(theme.inkDimC))
                    .textFieldStyle(.plain).font(monoFont(12))
                    .focused($focused)
                    .onSubmit {
                        let s = draft.trimmingCharacters(in: .whitespaces)
                        guard !s.isEmpty else { return }
                        let t = store.addTask(s, status: .doing)
                        store.activate(t.id)
                        draft = ""; open = false
                    }
            }
            .padding(.horizontal, 8).padding(.vertical, 7)
            .background(theme.bg2C)
            .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))

            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    if !doing.isEmpty { section("Working on", doing) }
                    if !todo.isEmpty { section("To do", todo) }
                    if doing.isEmpty && todo.isEmpty {
                        Text("no open tasks yet").font(monoFont(10)).foregroundStyle(theme.inkDimC).padding(8)
                    }
                }
            }
            .frame(maxHeight: 300)

            if store.activeID != nil {
                Button("stop working on this") { store.activate(nil); open = false }
                    .buttonStyle(.plain).font(monoFont(10)).foregroundStyle(theme.inkDimC)
                    .padding(.horizontal, 4)
            }
        }
        .padding(10)
        .frame(width: 340)
        .background(theme.panelC)
        .foregroundStyle(theme.inkC)
    }

    private func section(_ name: String, _ items: [TaskItem]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name.uppercased()).font(monoFont(9, .bold)).tracking(1.4).foregroundStyle(theme.inkDimC)
                .padding(.horizontal, 6).padding(.top, 4).padding(.bottom, 2)
            ForEach(items) { t in
                let on = store.activeID == t.id
                Button { store.activate(t.id); open = false } label: {
                    HStack(spacing: 8) {
                        Rectangle().fill(theme.subjectColor(store.subject(t.subjectID))).frame(width: 8, height: 8)
                        Text(t.title).font(monoFont(11, on ? .bold : .regular)).lineLimit(1)
                        Spacer(minLength: 4)
                        if let d = t.due {
                            Text(Due.label(d)).font(monoFont(9))
                                .foregroundStyle(Due.urgency(d) == .overdue ? Color(hex: theme.focus) : theme.inkDimC)
                        }
                    }
                    .padding(.horizontal, 6).padding(.vertical, 6)
                    .background(on ? theme.panel2C : .clear)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
