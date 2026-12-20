import AppKit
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

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let settings = AppSettings()
    lazy var engine = PomodoroEngine(settings: settings)
    private var window: NSWindow!
    private var pet: PetController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 540, height: 660),
                          styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = "Mochi"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.contentView = NSHostingView(rootView: MainView()
            .environmentObject(settings)
            .environmentObject(engine))
        window.setContentSize(window.contentView!.fittingSize)
        window.center()
        window.setFrameAutosaveName("MochiMain")
        window.makeKeyAndOrderFront(nil)

        pet = PetController(settings: settings, engine: engine)
        pet.onClick = { [weak self] in self?.showMainWindow() }

        engine.onStarted = { [weak self] _ in
            guard let self, self.settings.hideOnStart else { return }
            // let the button press animation land before the window goes
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { self.window.orderOut(nil) }
        }

        engine.onFinished = { [weak self] finished, autoNext in
            guard let self else { return }
            let wasFocus = finished == .focus
            if self.settings.notify {
                let task = self.settings.task.trimmingCharacters(in: .whitespaces)
                Notifier.post(
                    title: wasFocus ? "Focus done" : "Break over",
                    body: wasFocus ? (task.isEmpty ? "Time for a break." : "Nice work on \(task).") : "Back to it when you're ready.")
            }
            if !autoNext && self.settings.showOnFinish { self.showMainWindow() }
        }

        if settings.notify { Notifier.requestPermission() }
        NSApp.activate(ignoringOtherApps: true)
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
        let timer = NSMenu(title: "Timer")
        timer.addItem(withTitle: "Start / Pause", action: #selector(toggleTimer), keyEquivalent: "\r").target = self
        timer.addItem(withTitle: "Reset", action: #selector(resetTimer), keyEquivalent: "r").target = self
        let skip = timer.addItem(withTitle: "Skip", action: #selector(skipTimer), keyEquivalent: String(Character(UnicodeScalar(NSRightArrowFunctionKey)!)))
        skip.target = self
        timer.addItem(.separator())
        timer.addItem(withTitle: "Show Window", action: #selector(showMainWindow), keyEquivalent: "0").target = self
        timerItem.submenu = timer
        main.addItem(timerItem)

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
