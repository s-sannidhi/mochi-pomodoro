import Foundation
import Combine

enum TaskStatus: String, Codable, CaseIterable, Identifiable {
    case todo, doing, done
    var id: String { rawValue }
    var title: String {
        switch self {
        case .todo: return "To do"
        case .doing: return "Working on"
        case .done: return "Done"
        }
    }
}

/// A group of tasks, like a class or a project. `color` is one of the theme's accent keys.
struct Subject: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var color: String
}

struct TaskItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var subjectID: UUID?
    var status: TaskStatus = .todo
    var due: Date?
    /// The day you planned to work on it ("Today" list). Unfinished plans roll over.
    var planned: Date?
    var notes: String = ""
    var created = Date()
    var completed: Date?
    /// Focus blocks finished while this was the active task.
    var pomodoros: Int = 0
    var focusMinutes: Int = 0

    /// Checklist lines in the notes ("[ ] thing", "- [x] thing"), as (done, total).
    var checklist: (done: Int, total: Int)? {
        var done = 0, total = 0
        for raw in notes.split(separator: "\n", omittingEmptySubsequences: true) {
            var line = raw.drop { $0 == " " || $0 == "\t" }
            if line.hasPrefix("- ") || line.hasPrefix("* ") { line = line.dropFirst(2) }
            if line.hasPrefix("[ ]") { total += 1 }
            else if line.lowercased().hasPrefix("[x]") { total += 1; done += 1 }
        }
        return total > 0 ? (done, total) : nil
    }
}

/// Tasks and subjects, saved as JSON in Application Support so they survive
/// relaunches. Also remembers which task is active, for the timer and the pet.
final class TaskStore: ObservableObject {
    @Published var subjects: [Subject] = [] { didSet { scheduleSave() } }
    @Published var tasks: [TaskItem] = [] { didSet { scheduleSave() } }
    @Published var activeID: UUID? { didSet { scheduleSave() } }

    private struct Saved: Codable {
        var subjects: [Subject]
        var tasks: [TaskItem]
        var activeID: UUID?
    }

    private let url: URL
    private var saveWork: DispatchWorkItem?
    private var loading = false

    init(fileURL: URL? = nil) {
        if let fileURL {
            url = fileURL
        } else {
            let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("Mochi", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            url = dir.appendingPathComponent("tasks.json")
        }
        load()
    }

    // MARK: persistence

    private func load() {
        loading = true
        defer { loading = false }
        guard let data = try? Data(contentsOf: url) else { return }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        guard let s = try? dec.decode(Saved.self, from: data) else { return }
        subjects = s.subjects
        tasks = s.tasks
        activeID = s.activeID.flatMap { id in s.tasks.contains { $0.id == id } ? id : nil }
    }

    private func scheduleSave() {
        guard !loading else { return }
        saveWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.saveNow() }
        saveWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: w)
    }

    func saveNow() {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? enc.encode(Saved(subjects: subjects, tasks: tasks, activeID: activeID)) else { return }
        try? data.write(to: url, options: .atomic)
    }

    // MARK: lookups

    var active: TaskItem? { activeID.flatMap { id in tasks.first { $0.id == id } } }
    func subject(_ id: UUID?) -> Subject? { id.flatMap { id in subjects.first { $0.id == id } } }
    func task(_ id: UUID) -> TaskItem? { tasks.first { $0.id == id } }

    /// Tasks in a column, in the order they're shown: open work by due date
    /// (undated last), finished work newest first.
    func tasks(_ status: TaskStatus, matching keep: (TaskItem) -> Bool = { _ in true }) -> [TaskItem] {
        let list = tasks.filter { $0.status == status && keep($0) }
        if status == .done {
            return list.sorted { ($0.completed ?? $0.created) > ($1.completed ?? $1.created) }
        }
        return list.sorted { a, b in
            switch (a.due, b.due) {
            case let (x?, y?): return x == y ? a.created < b.created : x < y
            case (_?, nil): return true
            case (nil, _?): return false
            default: return a.created < b.created
            }
        }
    }

    // MARK: edits

    @discardableResult
    func addTask(_ title: String, subject: UUID? = nil, status: TaskStatus = .todo, due: Date? = nil) -> TaskItem {
        var t = TaskItem(title: title, subjectID: subject, status: status, due: due)
        if status == .done { t.completed = Date() }
        tasks.append(t)
        return t
    }

    /// Fires when a task is ticked off (Mochi cheers).
    let didComplete = PassthroughSubject<TaskItem, Never>()
    /// Fires when a task is added from quick capture.
    let didCapture = PassthroughSubject<TaskItem, Never>()

    func update(_ t: TaskItem) {
        guard let i = tasks.firstIndex(where: { $0.id == t.id }) else { return }
        var t = t
        let finishing = t.status == .done && tasks[i].status != .done
        defer { if finishing { didComplete.send(t) } }
        if finishing { t.completed = Date() }
        if t.status != .done { t.completed = nil }
        tasks[i] = t
        if t.status == .done && activeID == t.id { activeID = nil }
    }

    func setStatus(_ id: UUID, _ status: TaskStatus) {
        guard var t = task(id), t.status != status else { return }
        t.status = status
        update(t)
    }

    func delete(_ id: UUID) {
        tasks.removeAll { $0.id == id }
        if activeID == id { activeID = nil }
    }

    /// Make a task the one you're working on. Picking it moves it to "Working on".
    func activate(_ id: UUID?) {
        activeID = id
        if let id, let t = task(id), t.status != .doing { setStatus(id, .doing) }
    }

    func logFocus(minutes: Int) {
        guard let id = activeID, let i = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[i].pomodoros += 1
        tasks[i].focusMinutes += minutes
    }

    @discardableResult
    func addSubject(_ name: String, color: String) -> Subject {
        let s = Subject(name: name, color: color)
        subjects.append(s)
        return s
    }

    func updateSubject(_ s: Subject) {
        guard let i = subjects.firstIndex(where: { $0.id == s.id }) else { return }
        subjects[i] = s
    }

    /// Removes the subject; its tasks stay, just ungrouped.
    func deleteSubject(_ id: UUID) {
        subjects.removeAll { $0.id == id }
        for i in tasks.indices where tasks[i].subjectID == id { tasks[i].subjectID = nil }
    }

    /// (done, total) over every task the filter keeps, for progress bars.
    func progress(_ keep: (TaskItem) -> Bool) -> (done: Int, total: Int) {
        let list = tasks.filter(keep)
        return (list.filter { $0.status == .done }.count, list.count)
    }

    // MARK: today

    static func day(_ d: Date) -> Date { Calendar.current.startOfDay(for: d) }
    static var today: Date { day(Date()) }

    /// Planned for today, or planned earlier and still not done.
    func isPlanned(_ t: TaskItem) -> Bool {
        guard let p = t.planned, t.status != .done else { return false }
        return Self.day(p) <= Self.today
    }

    /// Everything that belongs on the Today list: overdue, due today, planned,
    /// or finished today.
    func isToday(_ t: TaskItem) -> Bool {
        if t.status == .done { return t.completed.map { Self.day($0) == Self.today } ?? false }
        if let d = t.due, Self.day(d) <= Self.today { return true }
        return isPlanned(t)
    }

    func plan(_ id: UUID, _ on: Bool) {
        guard let i = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[i].planned = on ? Self.today : nil
    }

    func setDue(_ id: UUID, _ day: Date?) {
        guard let i = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[i].due = day.map(Self.day)
    }

    /// Open tasks whose due date has passed.
    var overdue: [TaskItem] {
        tasks.filter { t in t.status != .done && (t.due.map { Self.day($0) < Self.today } ?? false) }
    }

    func clearDone() {
        tasks.removeAll { $0.status == .done }
    }
}

// MARK: - due dates

enum Due {
    enum Urgency { case overdue, today, soon, later }

    static func urgency(_ d: Date, now: Date = Date()) -> Urgency {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let day = cal.startOfDay(for: d)
        if day < today { return .overdue }
        if day == today { return .today }
        if let week = cal.date(byAdding: .day, value: 7, to: today), day <= week { return .soon }
        return .later
    }

    /// "today", "tomorrow", "fri", "dec 30", "2 days ago"
    static func label(_ d: Date, now: Date = Date()) -> String {
        let cal = Calendar.current
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: now), to: cal.startOfDay(for: d)).day ?? 0
        switch days {
        case 0: return "today"
        case 1: return "tomorrow"
        case -1: return "yesterday"
        case ..<(-1): return "\(-days)d late"
        case 2...6:
            let f = DateFormatter(); f.dateFormat = "EEE"
            return f.string(from: d).lowercased()
        default:
            let f = DateFormatter(); f.dateFormat = "MMM d"
            return f.string(from: d).lowercased()
        }
    }
}
