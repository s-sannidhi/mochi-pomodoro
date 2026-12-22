import Combine
import Foundation
import UserNotifications

/// Schedules a morning summary (due today, overdue, planned) and an evening
/// heads-up for what's due tomorrow, a week ahead. Rebuilt whenever tasks or
/// the reminder settings change, so the text is always current.
final class Reminders {
    private let settings: AppSettings
    private let store: TaskStore
    private var bag = Set<AnyCancellable>()
    private let days = 7

    init(settings: AppSettings, store: TaskStore) {
        self.settings = settings
        self.store = store
        let changes: [AnyPublisher<Void, Never>] = [
            store.$tasks.map { _ in () }.eraseToAnyPublisher(),
            settings.$remindMorning.map { _ in () }.eraseToAnyPublisher(),
            settings.$morningAt.map { _ in () }.eraseToAnyPublisher(),
            settings.$remindEvening.map { _ in () }.eraseToAnyPublisher(),
            settings.$eveningAt.map { _ in () }.eraseToAnyPublisher(),
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged).map { _ in () }.eraseToAnyPublisher(),
        ]
        Publishers.MergeMany(changes)
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] in self?.reschedule() }
            .store(in: &bag)
    }

    static let prefix = "mochi.remind."

    func reschedule() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let center = UNUserNotificationCenter.current()
        let ids = (0..<days).flatMap { ["\(Self.prefix)m.\($0)", "\(Self.prefix)e.\($0)"] }
        center.removePendingNotificationRequests(withIdentifiers: ids)

        let cal = Calendar.current
        let today = TaskStore.today
        let now = Date()
        let open = store.tasks.filter { $0.status != .done }

        for k in 0..<days {
            guard let day = cal.date(byAdding: .day, value: k, to: today) else { continue }

            if settings.remindMorning, let at = time(settings.morningAt, on: day), at > now {
                let due = open.filter { $0.due.map { TaskStore.day($0) == day } ?? false }
                let late = open.filter { $0.due.map { TaskStore.day($0) < day } ?? false }
                let planned = k == 0 ? open.filter { store.isPlanned($0) && !due.contains($0) && !late.contains($0) } : []
                var lines: [String] = []
                if !due.isEmpty { lines.append("Due today: \(names(due)).") }
                if !late.isEmpty { lines.append(late.count == 1 ? "Overdue: \(names(late))." : "\(late.count) overdue: \(names(late)).") }
                if !planned.isEmpty { lines.append("Planned: \(names(planned)).") }
                if !lines.isEmpty {
                    add("\(Self.prefix)m.\(k)", at: at, title: "Good morning", body: lines.joined(separator: " "))
                }
            }

            if settings.remindEvening, let at = time(settings.eveningAt, on: day), at > now,
               let next = cal.date(byAdding: .day, value: 1, to: day) {
                let due = open.filter { $0.due.map { TaskStore.day($0) == next } ?? false }
                if !due.isEmpty {
                    add("\(Self.prefix)e.\(k)", at: at, title: due.count == 1 ? "Due tomorrow" : "\(due.count) things due tomorrow",
                        body: names(due, max: 3))
                }
            }
        }
    }

    private func time(_ minutes: Int, on day: Date) -> Date? {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day)
    }

    private func names(_ ts: [TaskItem], max: Int = 2) -> String {
        let titles = ts.sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }.map(\.title)
        if titles.count <= max { return ListFormatter.localizedString(byJoining: titles) }
        return titles.prefix(max).joined(separator: ", ") + " and \(titles.count - max) more"
    }

    private func add(_ id: String, at: Date, title: String, body: String) {
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        c.sound = .default
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: at)
        let req = UNNotificationRequest(identifier: id, content: c,
                                        trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
        UNUserNotificationCenter.current().add(req)
    }
}
