import AppKit
import Combine
import SwiftUI
import UserNotifications

enum Notifier {
    /// UNUserNotificationCenter needs a real bundle; skip quietly when run unbundled.
    private static var available: Bool { Bundle.main.bundleIdentifier != nil }

    static func requestPermission() {
        guard available else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func post(title: String, body: String) {
        guard available else { return }
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, UNUserNotificationCenterDelegate {
    let settings = AppSettings()
    lazy var engine = PomodoroEngine(settings: settings)
    let store = TaskStore()
    private var window: NSWindow!
    private var pet: PetController!
    private var capture: QuickCapture!
    private var reminders: Reminders!
    private var bag = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        migrateOldTask()

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 980, height: 800),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = "Mochi"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.contentView = NSHostingView(rootView: MainView()
            .environmentObject(settings)
            .environmentObject(engine)
            .environmentObject(store))
        let minSize = NSSize(width: 800, height: 760)
        window.contentMinSize = minSize
        window.setContentSize(NSSize(width: 980, height: 800))
        window.center()
        window.setFrameAutosaveName("MochiMainWindow")
        // a frame saved by an older, smaller layout would clip the timer page
        let content = window.contentRect(forFrameRect: window.frame).size
        if content.width < minSize.width || content.height < minSize.height {
            window.setContentSize(NSSize(width: max(content.width, minSize.width), height: max(content.height, minSize.height)))
        }
        window.makeKeyAndOrderFront(nil)

        capture = QuickCapture(settings: settings, store: store, engine: engine)
        HotKey.action = { [weak self] in self?.capture.toggle() }
        settings.$captureKey.removeDuplicates().sink { HotKey.register($0) }.store(in: &bag)
        NotificationCenter.default.publisher(for: .quickCapture)
            .sink { [weak self] _ in self?.capture.show() }.store(in: &bag)

        pet = PetController(settings: settings, engine: engine, store: store)
        pet.onOpen = { [weak self] in self?.showMainWindow() }
        pet.onCapture = { [weak self] in self?.capture.show() }
        pet.onShowToday = { [weak self] in self?.showPage(.tasks(.today)) }

        reminders = Reminders(settings: settings, store: store)
        if Bundle.main.bundleIdentifier != nil { UNUserNotificationCenter.current().delegate = self }

        engine.onStarted = { [weak self] _ in
            guard let self, self.settings.hideOnStart else { return }
            // let the button press animation land before the window goes
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { self.window.orderOut(nil) }
        }

        engine.onFinished = { [weak self] finished, autoNext in
            guard let self else { return }
            let wasFocus = finished == .focus
            if wasFocus { self.store.logFocus(minutes: self.settings.focusMin) }
            // just hit the daily goal: cheer once the phase sign is down
            if wasFocus && self.settings.todayCount == self.settings.dailyGoal {
                DispatchQueue.main.asyncAfter(deadline: .now() + PomodoroEngine.announceLength + 0.3) {
                    self.pet.cheer("GOAL MET!", seconds: 3.4)
                }
            }
            if self.settings.notify {
                let task = self.store.active?.title ?? ""
                Notifier.post(
                    title: wasFocus ? "Focus done" : "Break over",
                    body: wasFocus ? (task.isEmpty ? "Time for a break." : "Nice work on \(task).") : "Back to it when you're ready.")
            }
            if !autoNext && self.settings.showOnFinish { self.showMainWindow() }
        }

        if settings.notify || settings.remindMorning || settings.remindEvening { Notifier.requestPermission() }
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationWillTerminate(_ notification: Notification) { store.saveNow() }

    // banners even while Mochi is in front; clicking one opens the window
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let reminder = response.notification.request.identifier.hasPrefix(Reminders.prefix)
        DispatchQueue.main.async {
            if reminder { self.showPage(.tasks(.today)) } else { self.showMainWindow() }
        }
        completionHandler()
    }

    /// Before tasks existed there was a free-text "working on" field; turn it into a task.
    private func migrateOldTask() {
        let old = settings.task.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !old.isEmpty else { return }
        if store.tasks.isEmpty && old.count > 1 {
            let t = store.addTask(old, status: .doing)
            store.activate(t.id)
        }
        settings.task = ""
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMainWindow()
        return true
    }

    @objc func showMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    @objc private func toggleTimer() { engine.toggle() }
    @objc private func resetTimer() { engine.reset() }
    @objc private func skipTimer() { engine.skip() }
    @objc private func showFocusPage() { showPage(.focus) }
    @objc private func showTodayPage() { showPage(.tasks(.today)) }
    @objc private func showAllTasksPage() { showPage(.tasks(.all)) }
    @objc private func newTask() { capture.show() }
    private func showPage(_ p: AppPage) {
        showMainWindow()
        NotificationCenter.default.post(name: .showPage, object: p)
    }
    @objc private func openSettings() {
        showMainWindow()
        NotificationCenter.default.post(name: .openSettings, object: nil)
    }

    private func buildMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Mochi", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Settings\u{2026}", action: #selector(openSettings), keyEquivalent: ",").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Mochi", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Quit Mochi", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let fileItem = NSMenuItem()
        let file = NSMenu(title: "File")
        file.addItem(withTitle: "New Task\u{2026}", action: #selector(newTask), keyEquivalent: "n").target = self
        fileItem.submenu = file
        main.addItem(fileItem)

        // Needed so copy/paste work in the task field.
        let editItem = NSMenuItem()
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        main.addItem(editItem)

        let timerItem = NSMenuItem()
        let timer = NSMenu(title: "Focus")
        timer.addItem(withTitle: "Start / Pause", action: #selector(toggleTimer), keyEquivalent: "\r").target = self
        timer.addItem(withTitle: "Reset", action: #selector(resetTimer), keyEquivalent: "r").target = self
        let skip = timer.addItem(withTitle: "Skip", action: #selector(skipTimer), keyEquivalent: String(Character(UnicodeScalar(NSRightArrowFunctionKey)!)))
        skip.target = self
        timer.addItem(.separator())
        timer.addItem(withTitle: "Show Window", action: #selector(showMainWindow), keyEquivalent: "0").target = self
        timerItem.submenu = timer
        main.addItem(timerItem)

        let viewItem = NSMenuItem()
        let view = NSMenu(title: "View")
        view.addItem(withTitle: "Focus", action: #selector(showFocusPage), keyEquivalent: "1").target = self
        view.addItem(withTitle: "Today", action: #selector(showTodayPage), keyEquivalent: "2").target = self
        view.addItem(withTitle: "All Tasks", action: #selector(showAllTasksPage), keyEquivalent: "3").target = self
        viewItem.submenu = view
        main.addItem(viewItem)

        let windowItem = NSMenuItem()
        let win = NSMenu(title: "Window")
        win.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        win.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowItem.submenu = win
        main.addItem(windowItem)
        NSApp.windowsMenu = win

        NSApp.mainMenu = main
    }
}
