import AppKit
import Carbon.HIToolbox
import Combine
import SwiftUI

// MARK: - global shortcut

/// A system-wide shortcut through Carbon's hot key API, which needs no
/// accessibility permission.
enum HotKey {
    struct Choice: Identifiable {
        let id: String
        let label: String
        let keyCode: Int
        let mods: Int
    }

    static let choices: [Choice] = [
        Choice(id: "opt-space", label: "\u{2325} Space", keyCode: kVK_Space, mods: optionKey),
        Choice(id: "ctrl-opt-space", label: "\u{2303}\u{2325} Space", keyCode: kVK_Space, mods: controlKey | optionKey),
        Choice(id: "shift-cmd-space", label: "\u{21e7}\u{2318} Space", keyCode: kVK_Space, mods: shiftKey | cmdKey),
        Choice(id: "ctrl-opt-n", label: "\u{2303}\u{2325} N", keyCode: kVK_ANSI_N, mods: controlKey | optionKey),
        Choice(id: "ctrl-opt-t", label: "\u{2303}\u{2325} T", keyCode: kVK_ANSI_T, mods: controlKey | optionKey),
    ]

    static func choice(_ id: String) -> Choice? { choices.first { $0.id == id } }

    /// True when the last registration was refused (usually another app owns it).
    private(set) static var failed = false
    static var action: (() -> Void)?

    private static var ref: EventHotKeyRef?
    private static var handlerInstalled = false

    static func register(_ id: String) {
        if let ref { UnregisterEventHotKey(ref); self.ref = nil }
        failed = false
        guard let c = choice(id) else { return }
        if !handlerInstalled {
            var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, _, _ -> OSStatus in
                DispatchQueue.main.async { HotKey.action?() }
                return noErr
            }, 1, &spec, nil, nil)
            handlerInstalled = true
        }
        var r: EventHotKeyRef?
        let status = RegisterEventHotKey(UInt32(c.keyCode), UInt32(c.mods),
                                         EventHotKeyID(signature: OSType(0x4D4F4348), id: 1),
                                         GetApplicationEventTarget(), 0, &r)
        if status == noErr { ref = r } else { failed = true }
    }
}

// MARK: - parsing "Read ch 5 #calc @fri"

struct CaptureDraft {
    var title = ""
    var subject: Subject?
    var due: Date?

    /// `#word` picks a subject (by name, ignoring case and spaces), `@word` a due
    /// date: today, tomorrow/tmr, a weekday, next week, +3, 12/5 or 12/5/27.
    /// Tokens that don't match stay in the title.
    static func parse(_ text: String, subjects: [Subject]) -> CaptureDraft {
        var d = CaptureDraft()
        var words: [String] = []
        for w in text.split(separator: " ", omittingEmptySubsequences: true).map(String.init) {
            if w.hasPrefix("#"), w.count > 1, d.subject == nil, let s = matchSubject(String(w.dropFirst()), subjects) {
                d.subject = s
            } else if w.hasPrefix("@"), w.count > 1, d.due == nil, let day = parseDay(String(w.dropFirst())) {
                d.due = day
            } else {
                words.append(w)
            }
        }
        d.title = words.joined(separator: " ")
        return d
    }

    private static func squash(_ s: String) -> String {
        s.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    static func matchSubject(_ q: String, _ subjects: [Subject]) -> Subject? {
        let k = squash(q)
        guard !k.isEmpty else { return nil }
        return subjects.first { squash($0.name) == k }
            ?? subjects.first { squash($0.name).hasPrefix(k) }
            ?? subjects.first { squash($0.name).contains(k) }
    }

    static func parseDay(_ raw: String) -> Date? {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let w = raw.lowercased().trimmingCharacters(in: .punctuationCharacters.subtracting(CharacterSet(charactersIn: "/+")))
        func add(_ n: Int) -> Date? { cal.date(byAdding: .day, value: n, to: today) }
        switch w {
        case "today", "tod", "tonight": return today
        case "tomorrow", "tmr", "tmrw", "tom": return add(1)
        case "nextweek", "next-week", "week": return add(7)
        default: break
        }
        if w.hasPrefix("+"), let n = Int(w.dropFirst()) { return add(n) }
        if w.hasSuffix("d"), let n = Int(w.dropLast()) { return add(n) }
        let days = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
        if w.count >= 3, let i = days.firstIndex(where: { w.hasPrefix($0) }) {
            let now = cal.component(.weekday, from: today) - 1
            return add((i - now + 7) % 7)
        }
        let parts = w.split(separator: "/").compactMap { Int($0) }
        if parts.count >= 2, (1...12).contains(parts[0]), (1...31).contains(parts[1]) {
            var c = cal.dateComponents([.year], from: today)
            c.month = parts[0]; c.day = parts[1]
            if parts.count == 3 { c.year = parts[2] < 100 ? 2000 + parts[2] : parts[2] }
            guard var date = cal.date(from: c) else { return nil }
            if parts.count == 2 && date < today { date = cal.date(byAdding: .year, value: 1, to: date) ?? date }
            return date
        }
        return nil
    }
}

// MARK: - panel

final class CaptureModel: ObservableObject {
    @Published var text = ""
    @Published var focusToken = 0
}

/// A borderless panel that can take typing without pulling Mochi's main window forward.
final class CapturePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class QuickCapture: NSObject, NSWindowDelegate {
    private let settings: AppSettings
    private let store: TaskStore
    private let engine: PomodoroEngine
    private let model = CaptureModel()
    private var panel: CapturePanel!

    init(settings: AppSettings, store: TaskStore, engine: PomodoroEngine) {
        self.settings = settings
        self.store = store
        self.engine = engine
        super.init()
        panel = CapturePanel(contentRect: NSRect(x: 0, y: 0, width: 600, height: 150),
                             styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .modalPanel
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.delegate = self
        let host = NSHostingView(rootView: QuickCaptureView(
            model: model, settings: settings, store: store,
            submit: { [weak self] start in self?.submit(start: start) },
            cancel: { [weak self] in self?.hide() }))
        panel.contentView = host
    }

    var isShown: Bool { panel.isVisible }

    func toggle() { isShown ? hide() : show() }

    func show() {
        model.text = ""
        let size = (panel.contentView as? NSHostingView<QuickCaptureView>)?.fittingSize ?? NSSize(width: 600, height: 150)
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        let f = screen?.visibleFrame ?? .zero
        panel.setFrame(NSRect(x: (f.midX - size.width / 2).rounded(), y: (f.minY + f.height * 0.68).rounded(),
                              width: size.width, height: size.height), display: true)
        panel.makeKeyAndOrderFront(nil)
        model.focusToken += 1
    }

    func hide() { panel.orderOut(nil) }

    func windowDidResignKey(_ notification: Notification) { hide() }

    private func submit(start: Bool) {
        let d = CaptureDraft.parse(model.text, subjects: store.subjects)
        let title = d.title.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        let t = store.addTask(title, subject: d.subject?.id, status: start ? .doing : .todo, due: d.due)
        if start {
            store.activate(t.id)
            if !engine.isRunning && engine.phase == .focus { engine.start() }
        }
        store.didCapture.send(t)
        hide()
    }
}

// MARK: - view

struct QuickCaptureView: View {
    @ObservedObject var model: CaptureModel
    @ObservedObject var settings: AppSettings
    @ObservedObject var store: TaskStore
    var submit: (Bool) -> Void
    var cancel: () -> Void
    @FocusState private var focused: Bool

    private var theme: Theme { settings.themeValue }

    var body: some View {
        let draft = CaptureDraft.parse(model.text, subjects: store.subjects)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                SpriteView(mascot: settings.mascot, pose: .idle, palette: theme.spritePalette(cat: settings.catColor), scale: 1.5)
                TextField("", text: $model.text, prompt: Text("New task").foregroundStyle(theme.inkDimC.opacity(0.8)))
                    .textFieldStyle(.plain)
                    .font(ui(20))
                    .focused($focused)
                    .onSubmit { submit(NSEvent.modifierFlags.contains(.command)) }
                    .onExitCommand(perform: cancel)
            }
            .padding(.horizontal, 18).padding(.vertical, 14)

            HStack(spacing: 6) {
                if let s = draft.subject {
                    Pill(text: s.name, color: theme.subjectColor(s), theme: theme)
                } else if !store.subjects.isEmpty {
                    Text("#subject").font(ui(11.5)).foregroundStyle(theme.inkDimC.opacity(0.7))
                }
                if let d = draft.due {
                    Pill(text: "Due " + Due.label(d), color: Due.urgency(d) == .later ? theme.inkDimC : Color(hex: theme.accents["yellow"] ?? theme.accent), theme: theme)
                } else {
                    Text("@tomorrow").font(ui(11.5)).foregroundStyle(theme.inkDimC.opacity(0.7))
                }
                Spacer()
                key("\u{21a9}", "Add")
                key("\u{2318}\u{21a9}", "Add & start")
                key("esc", "Close")
            }
            .padding(.horizontal, 18).padding(.vertical, 9)
            .background(theme.inkC.opacity(0.03))
            .overlay(alignment: .top) { Rectangle().fill(theme.lineC).frame(height: 1) }
        }
        .frame(width: 600)
        .background(RoundedRectangle(cornerRadius: 14).fill(theme.panelC))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(theme.inkC.opacity(0.14), lineWidth: 1))
        .foregroundStyle(theme.inkC)
        .preferredColorScheme(theme.isDark ? .dark : .light)
        .onAppear { focused = true }
        .onChange(of: model.focusToken) { _, _ in focused = true }
    }

    private func key(_ k: String, _ label: String) -> some View {
        HStack(spacing: 4) {
            Text(k).font(ui(10.5, .medium))
                .padding(.horizontal, 5).padding(.vertical, 1.5)
                .background(RoundedRectangle(cornerRadius: 4).fill(theme.inkC.opacity(0.08)))
            Text(label).font(ui(11))
        }
        .foregroundStyle(theme.inkDimC)
        .padding(.leading, 6)
    }
}
