import AppKit
import SwiftUI
import Combine

// MARK: - model + view

final class PetModel: ObservableObject {
    @Published var pose: Pose = .idle
    @Published var flip = false
    @Published var hovering = false
    @Published var dragging = false
    @Published var bob: CGFloat = 0
    @Published var line: String?
    /// A cheer sign ("NICE!") and when it went up.
    @Published var sign: String?
    @Published var signAt = Date()
    /// Something's overdue: a little sweat drop.
    @Published var worried = false
    @Published var drop: Double = 0
}

/// Just the sprite, pinned to the bottom of a fixed-size panel. The panel never
/// resizes on hover, so nothing jumps.
struct PetView: View {
    @ObservedObject var model: PetModel
    @ObservedObject var settings: AppSettings

    var body: some View {
        let pal = settings.themeValue.spritePalette(cat: settings.catColor)
        let s = CGFloat(settings.petSize)
        SpriteView(mascot: settings.mascot, pose: model.pose, palette: pal, scale: s, flip: model.flip)
            .overlay(alignment: .topTrailing) {
                if model.worried { SweatDrop(scale: s, color: settings.themeValue.accents["blue"] ?? "#89b4fa", t: model.drop) }
            }
            .offset(y: model.bob)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

/// A pixel sweat drop beside his head that slides down and fades, over and over.
struct SweatDrop: View {
    var scale: CGFloat
    var color: String
    var t: Double          // 0...1 through one drip

    private static let grid = [".x.", "xxx", "xwx", ".x."]

    var body: some View {
        let c = Color(hex: color)
        VStack(spacing: 0) {
            ForEach(0..<Self.grid.count, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(Array(Self.grid[r].enumerated()), id: \.offset) { _, ch in
                        Rectangle()
                            .fill(ch == "x" ? c : (ch == "w" ? Color.white.opacity(0.85) : .clear))
                            .frame(width: scale, height: scale)
                    }
                }
            }
        }
        .opacity(t < 0.75 ? 1 : max(0, 1 - (t - 0.75) * 4))
        .offset(x: -scale * 3, y: scale * (3 + CGFloat(Int(t * 4))))
    }
}

/// A little signboard on a stick: "BREAK TIME!" or "WORK TIME!". Pops in,
/// wobbles, and settles.
struct PhaseSign: View {
    var phase: Phase
    var age: TimeInterval
    var theme: Theme

    var body: some View {
        SignBoard(text: phase == .focus ? "WORK TIME!" : "BREAK TIME!", color: theme.phaseColor(phase), age: age, theme: theme)
    }
}

struct SignBoard: View {
    var text: String
    var color: Color
    var age: TimeInterval
    var theme: Theme

    var body: some View {
        let pop = age < 0.22 ? 0.55 + 0.55 * sin(min(1, age / 0.22) * .pi / 2) : 1.1 - 0.1 * min(1, (age - 0.22) / 0.15)
        let wobble = sin(age * 11) * 7 * exp(-age * 2.2)
        VStack(spacing: 0) {
            Text(text)
                .font(monoFont(15, .heavy)).tracking(1.5)
                .foregroundStyle(theme.borderC)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .pixelBox(color, theme.borderC, drop: 3)
            Rectangle().fill(Color(hex: theme.accents["peach"] ?? "#fab387"))
                .frame(width: 10, height: 16)
                .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
                .offset(y: -1)
        }
        .scaleEffect(pop, anchor: .bottom)
        .rotationEffect(.degrees(wobble), anchor: .bottom)
        .padding(.horizontal, 14).padding(.top, 10)
    }
}

/// The hover bubble: dial + time left, or a short line like "NICE!".
/// Lives in its own click-through panel above the pet.
struct BubbleView: View {
    @ObservedObject var model: PetModel
    @ObservedObject var settings: AppSettings
    @ObservedObject var engine: PomodoroEngine
    @ObservedObject var store: TaskStore

    var body: some View {
        if let sign = model.sign {
            TimelineView(.animation) { ctx in
                SignBoard(text: sign, color: Color(hex: settings.themeValue.accents["yellow"] ?? "#f9e2af"),
                          age: ctx.date.timeIntervalSince(model.signAt), theme: settings.themeValue)
                    .fixedSize()
            }
        } else if engine.isCheering && model.line == nil {
            TimelineView(.animation) { _ in
                PhaseSign(phase: engine.announcePhase, age: engine.announceAge, theme: settings.themeValue)
                    .fixedSize()
            }
        } else {
            info
        }
    }

    private var info: some View {
        let theme = settings.themeValue
        let pal = theme.spritePalette(cat: settings.catColor)
        let phaseC = theme.phaseColor(engine.phase)
        return VStack(alignment: .leading, spacing: 8) {
          HStack(spacing: 10) {
            if model.line == nil {
                DialView(fraction: engine.fraction, fill: phaseC, palette: pal, size: 45)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(engine.phase.title.uppercased())
                    .font(monoFont(9, .bold)).tracking(1.4).foregroundStyle(phaseC)
                if let line = model.line {
                    Text(line).font(monoFont(13, .bold)).foregroundStyle(theme.inkC)
                } else {
                    Text(PomodoroEngine.format(engine.remaining))
                        .font(monoFont(20, .bold)).foregroundStyle(theme.inkC)
                        .monospacedDigit()
                    Text(engine.isRunning ? "LEFT" : (engine.remaining > 0 ? "PAUSED" : "DONE!"))
                        .font(monoFont(9)).tracking(1.2).foregroundStyle(theme.inkDimC)
                }
            }
          }
          // the task he's helping with
          if model.line == nil, let t = store.active {
              let subject = store.subject(t.subjectID)
              VStack(alignment: .leading, spacing: 3) {
                  Rectangle().fill(theme.borderC.opacity(0.5)).frame(height: 2)
                  HStack(spacing: 6) {
                      Rectangle().fill(theme.subjectColor(subject)).frame(width: 7, height: 7)
                      Text(subject?.name.uppercased() ?? "WORKING ON")
                          .font(monoFont(8, .bold)).tracking(1.2).foregroundStyle(theme.inkDimC)
                          .lineLimit(1)
                  }
                  .padding(.top, 3)
                  Text(t.title).font(monoFont(11, .bold)).foregroundStyle(theme.inkC)
                      .lineLimit(2)
                      .fixedSize(horizontal: false, vertical: true)
                  if let c = t.checklist {
                      HStack(spacing: 6) {
                          PixelBar(fraction: Double(c.done) / Double(c.total), fill: theme.subjectColor(subject ?? Subject(name: "", color: "teal")),
                                   theme: theme, cells: 12, height: 5)
                          Text("\(c.done)/\(c.total)").font(monoFont(9)).foregroundStyle(theme.inkDimC)
                      }
                      .padding(.top, 1)
                  }
                  if let d = t.due {
                      Text("due " + Due.label(d)).font(monoFont(9))
                          .foregroundStyle(Due.urgency(d) == .overdue ? Color(hex: theme.focus) : theme.inkDimC)
                  }
              }
              .frame(width: 180, alignment: .leading)
          }
          if model.line == nil, settings.petReact {
              let late = store.overdue.count
              if late > 0 {
                  Text("\(late) OVERDUE").font(monoFont(9, .bold)).tracking(1.2)
                      .foregroundStyle(Color(hex: theme.focus))
              }
          }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .fixedSize()
        .pixelBox(theme.panelC, theme.borderC, drop: 4)
        .padding(6)          // room for the drop shadow
        .fixedSize()
    }
}

// MARK: - window plumbing

/// Borderless, non-activating, always-on-top panel that never steals focus.
final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Owns mouse handling for the panel. Tracking uses `.activeAlways` so hover
/// works while you're in another app, which is the whole point of Mochi.
/// A press that moves more than a few points is a drag; otherwise it's a click.
final class PetContainerView: NSView {
    var onEnter: (() -> Void)?
    var onExit: (() -> Void)?
    var onClick: (() -> Void)?
    var onDragBegan: (() -> Void)?
    var onDrag: ((CGFloat, CGFloat) -> Void)?
    var onDragEnded: (() -> Void)?

    private var area: NSTrackingArea?
    private var downAt: NSPoint?
    private var isDragging = false

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let area { removeTrackingArea(area) }
        let a = NSTrackingArea(rect: .zero,
                               options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                               owner: self, userInfo: nil)
        addTrackingArea(a)
        area = a
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        // A fully transparent pixel lets the mouse fall through to the window
        // below, which made hover flicker in the gaps between ears and legs.
        // An all-but-invisible fill makes the whole box count as "on Mochi".
        wantsLayer = true
        layer?.backgroundColor = NSColor(white: 0, alpha: 0.004).cgColor
    }
    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseEntered(with event: NSEvent) { onEnter?() }
    override func mouseExited(with event: NSEvent) { if !isDragging { onExit?() } }

    override func mouseDown(with event: NSEvent) {
        downAt = NSEvent.mouseLocation
        isDragging = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let downAt else { return }
        let now = NSEvent.mouseLocation
        let dx = now.x - downAt.x, dy = now.y - downAt.y
        if !isDragging && hypot(dx, dy) > 4 {
            isDragging = true
            NSCursor.closedHand.push()
            onDragBegan?()
        }
        if isDragging { onDrag?(dx, dy) }
    }

    override func mouseUp(with event: NSEvent) {
        if isDragging {
            NSCursor.pop()
            isDragging = false
            onDragEnded?()
        } else {
            onClick?()
        }
        downAt = nil
    }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
}

// MARK: - controller

final class PetController {
    var onOpen: (() -> Void)?
    var onCapture: (() -> Void)?
    var onShowToday: (() -> Void)?

    private let settings: AppSettings
    private let engine: PomodoroEngine
    private let store: TaskStore
    private let model = PetModel()
    private let panel: PetPanel
    private let container: PetContainerView
    private let bubble: PetPanel
    private let bubbleHost: NSHostingView<BubbleView>
    private var bubbleShown = false
    private var timer: Timer?
    private var bag = Set<AnyCancellable>()

    // motion state (x, y are the cat's bottom-left corner in screen points)
    private var x: CGFloat = 80
    private var y: CGFloat = 0
    private var targetX: CGFloat = 300
    private var walking = false
    private var pauseT: Double = 1.5
    private var walkT: Double = 0
    private var walkFrame = false
    private var blinkT: Double = 2
    private var blinking = false
    private var clock: Double = 0
    private var hopT: Double = 0
    private var lineUntil: Date = .distantPast
    private var signUntil: Date = .distantPast
    private var worryCheckT: Double = 0
    private var nextWorryLine: Date = Date().addingTimeInterval(4)
    private var lastStamp = CACurrentMediaTime()
    private var dragOrigin: CGPoint = .zero

    private let headroom: CGFloat = 14
    private let snapDistance: CGFloat = 60
    private let nearbyRadius: CGFloat = 180

    init(settings: AppSettings, engine: PomodoroEngine, store: TaskStore) {
        self.settings = settings
        self.engine = engine
        self.store = store

        panel = PetPanel(contentRect: NSRect(x: 0, y: 0, width: 120, height: 120),
                         styleMask: [.borderless, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = true
        panel.isMovableByWindowBackground = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.ignoresMouseEvents = false

        bubble = PetPanel(contentRect: NSRect(x: 0, y: 0, width: 200, height: 90),
                          styleMask: [.borderless, .nonactivatingPanel],
                          backing: .buffered, defer: false)
        bubble.isOpaque = false
        bubble.backgroundColor = .clear
        bubble.hasShadow = false
        bubble.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        bubble.hidesOnDeactivate = false
        bubble.ignoresMouseEvents = true      // never steals hover or clicks
        bubble.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        bubbleHost = NSHostingView(rootView: BubbleView(model: model, settings: settings, engine: engine, store: store))
        bubble.contentView = bubbleHost

        container = PetContainerView(frame: panel.contentView!.bounds)
        container.autoresizingMask = [.width, .height]
        let host = NSHostingView(rootView: PetView(model: model, settings: settings))
        host.frame = container.bounds
        host.autoresizingMask = [.width, .height]
        container.addSubview(host)
        panel.contentView = container

        container.onEnter = { [weak self] in self?.setHover(true) }
        container.onExit = { [weak self] in self?.setHover(false) }
        container.onClick = { [weak self] in self?.clicked() }
        container.onDragBegan = { [weak self] in self?.dragBegan() }
        container.onDrag = { [weak self] dx, dy in self?.dragged(dx, dy) }
        container.onDragEnded = { [weak self] in self?.dragEnded() }

        goHome()

        settings.$petSize.dropFirst().receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.clampToScreen(); self?.layout() }.store(in: &bag)

        // Position settings changed in the settings sheet -> move him there.
        Publishers.MergeMany(
            settings.$petPlace.dropFirst().map { _ in () }.eraseToAnyPublisher(),
            settings.$petSide.dropFirst().map { _ in () }.eraseToAnyPublisher(),
            settings.$petDisplay.dropFirst().map { _ in () }.eraseToAnyPublisher()
        )
        .receive(on: RunLoop.main)
        .sink { [weak self] in self?.goHome() }
        .store(in: &bag)

        // the active task can change while the bubble is up; resize it to fit
        store.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateBubble() }.store(in: &bag)

        store.didComplete
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.taskFinished() }.store(in: &bag)
        store.didCapture
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self, self.settings.petReact else { return }
                self.hopT = 0.35
                self.say("GOT IT!", seconds: 2.2)
            }.store(in: &bag)

        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in self?.goHome() }.store(in: &bag)

        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in self?.frame() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    /// Arms up with a sign, little jumps.
    func cheer(_ text: String, seconds: Double = 2.8) {
        guard settings.petReact else { return }
        model.sign = text
        model.signAt = Date()
        signUntil = Date().addingTimeInterval(seconds)
        if settings.sound { Chip.shared.pop(volume: settings.volume) }
        layout()
    }

    private func taskFinished() {
        let todayLeft = store.tasks.filter { $0.status != .done && store.isToday($0) }.count
        let doneToday = store.tasks.filter { $0.completed.map { TaskStore.day($0) == TaskStore.today } ?? false }.count
        if todayLeft == 0 && doneToday > 1 { cheer("ALL DONE!", seconds: 3.4) }
        else { cheer(["NICE!", "DONE!", "YAY!", "GOOD JOB!"].randomElement()!) }
    }

    /// Puts him back at his home spot for the current settings.
    func goHome() {
        let s = screen
        switch settings.petPlace {
        case "free":
            x = s.minX + CGFloat(settings.petHomeX) * max(0, s.width - catW)
            y = s.minY + CGFloat(settings.petFreeY) * max(0, s.height - catH - headroom)
        default:
            switch settings.petSide {
            case "center": x = s.midX - catW / 2
            case "right": x = s.maxX - catW - 40
            case "custom": x = s.minX + CGFloat(settings.petHomeX) * max(0, s.width - catW)
            default: x = s.minX + 40
            }
            y = edgeY
        }
        walking = false
        pauseT = 1.2
        clampToScreen()
        layout()
    }

    // MARK: geometry

    private var scale: CGFloat { CGFloat(settings.petSize) }
    private var catW: CGFloat { CGFloat(Sprite.W) * scale }
    private var catH: CGFloat { CGFloat(Sprite.H) * scale }

    private var screen: NSRect {
        let chosen = NSScreen.screens.first { $0.localizedName == settings.petDisplay }
        return (chosen ?? NSScreen.main ?? NSScreen.screens.first)?.visibleFrame ?? .zero
    }

    /// Resting y for the bottom/top edge modes.
    private var edgeY: CGFloat {
        settings.petPlace == "top" ? screen.maxY - catH - headroom - 2 : screen.minY + 2
    }

    private var homeX: CGFloat {
        let s = screen
        switch settings.petSide {
        case "center": return s.midX - catW / 2
        case "right": return s.maxX - catW - 40
        case "custom": return s.minX + CGFloat(settings.petHomeX) * max(0, s.width - catW)
        default: return s.minX + 40
        }
    }

    private func clampToScreen() {
        let s = screen
        x = max(s.minX + 4, min(s.maxX - catW - 4, x))
        y = max(s.minY, min(s.maxY - catH - headroom, y))
    }

    private func pickTarget() {
        let s = screen
        var lo = s.minX + 8, hi = max(lo + 1, s.maxX - catW - 8)
        if settings.petRange == "nearby" || settings.petPlace == "free" {
            let home = settings.petPlace == "free"
                ? s.minX + CGFloat(settings.petHomeX) * max(0, s.width - catW)
                : homeX
            lo = max(lo, home - nearbyRadius)
            hi = min(hi, home + nearbyRadius)
            if hi <= lo { hi = lo + 1 }
        }
        targetX = CGFloat.random(in: lo...hi)
    }

    /// The pet panel is always exactly the sprite plus a little headroom for
    /// hops; the bubble sits in its own panel just above (or below, near the
    /// top of the screen).
    private func layout() {
        let rect = NSRect(x: x.rounded(), y: y.rounded(), width: catW, height: catH + headroom)
        if panel.frame != rect { panel.setFrame(rect, display: true) }
        updateBubble()
    }

    private func updateBubble() {
        let wants = panel.isVisible && !model.dragging
            && (engine.isCheering || model.sign != nil || (model.hovering && settings.petClock) || model.line != nil)
        guard wants else {
            if bubbleShown {
                bubbleShown = false
                NSAnimationContext.runAnimationGroup({ ctx in
                    ctx.duration = 0.12
                    bubble.animator().alphaValue = 0
                }, completionHandler: { [weak self] in
                    guard let self, !self.bubbleShown else { return }
                    self.bubble.orderOut(nil)
                })
            }
            return
        }

        let s = screen
        let size = bubbleHost.fittingSize
        let below = y + catH + headroom + size.height > s.maxY
        var bx = x + catW / 2 - size.width / 2
        bx = max(s.minX, min(s.maxX - size.width, bx))
        let by = below ? y - size.height + 4 : y + catH + headroom - 6
        let rect = NSRect(x: bx.rounded(), y: by.rounded(), width: size.width, height: size.height)
        if bubble.frame != rect { bubble.setFrame(rect, display: true) }

        if !bubbleShown {
            bubbleShown = true
            if !bubble.isVisible { bubble.alphaValue = 0 }
            bubble.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.12
                bubble.animator().alphaValue = 1
            }
        }
    }

    // MARK: interaction

    private func setHover(_ on: Bool) {
        guard model.hovering != on else { return }
        model.hovering = on
        layout()
    }

    private func clicked() {
        hopT = 0.35
        if settings.sound { Chip.shared.pop(volume: settings.volume) }
        showMenu()
    }

    // MARK: click menu

    private final class Handler: NSObject {
        let fn: () -> Void
        init(_ fn: @escaping () -> Void) { self.fn = fn }
        @objc func fire() { fn() }
    }

    private func item(_ title: String, symbol: String? = nil, key: String = "", enabled: Bool = true,
                      _ fn: (() -> Void)? = nil) -> NSMenuItem {
        let it = NSMenuItem(title: title, action: nil, keyEquivalent: key)
        if let symbol { it.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) }
        if let fn, enabled {
            let h = Handler(fn)
            it.target = h
            it.action = #selector(Handler.fire)
            it.representedObject = h      // keeps the handler alive with the item
        }
        it.isEnabled = enabled && fn != nil
        return it
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.appearance = NSAppearance(named: settings.themeValue.isDark ? .darkAqua : .aqua)

        // timer
        let fresh = engine.remaining >= engine.length(engine.phase)
        let time = PomodoroEngine.format(engine.remaining)
        let status = engine.isRunning ? "\(engine.phase.title) \u{b7} \(time) left"
            : fresh ? "\(engine.phase.title) \u{b7} \(time)" : "\(engine.phase.title) \u{b7} paused at \(time)"
        menu.addItem(item(status, enabled: false))
        if engine.isRunning {
            menu.addItem(item("Pause", symbol: "pause.fill") { [weak self] in self?.engine.pause() })
        } else {
            menu.addItem(item(fresh ? "Start \(engine.phase.title.lowercased())" : "Resume", symbol: "play.fill") { [weak self] in
                self?.engine.start()
            })
        }
        if engine.isRunning || !fresh {
            menu.addItem(item(engine.phase == .focus ? "Skip to break" : "Skip break", symbol: "forward.end.fill") { [weak self] in
                self?.engine.skip()
            })
        }
        menu.addItem(.separator())

        // tasks
        if let t = store.active {
            menu.addItem(item("Done with \u{201c}\(clip(t.title))\u{201d}", symbol: "checkmark.circle") { [weak self] in
                self?.store.setStatus(t.id, .done)
            })
        }
        let open = (store.tasks(.doing) + store.tasks(.todo)).prefix(14)
        if !open.isEmpty {
            let sw = item(store.active == nil ? "Work on\u{2026}" : "Switch task", symbol: "arrow.left.arrow.right", { })
            let sub = NSMenu()
            sub.autoenablesItems = false
            for t in open {
                let subj = store.subject(t.subjectID)?.name
                let it = item(clip(t.title) + (subj.map { "  \u{b7} \($0)" } ?? "")) { [weak self] in self?.store.activate(t.id) }
                it.state = t.id == store.activeID ? .on : .off
                sub.addItem(it)
            }
            if store.activeID != nil {
                sub.addItem(.separator())
                sub.addItem(item("Stop working on this") { [weak self] in self?.store.activate(nil) })
            }
            sw.submenu = sub
            menu.addItem(sw)
        }
        let capture = item("New task\u{2026}", symbol: "plus.circle") { [weak self] in self?.onCapture?() }
        if let k = HotKey.choice(settings.captureKey) { capture.title = "New task\u{2026}   \(k.label)" }
        menu.addItem(capture)
        let left = store.tasks.filter { $0.status != .done && store.isToday($0) }.count
        menu.addItem(item(left == 0 ? "Today" : "Today \u{b7} \(left) left", symbol: "sun.max") { [weak self] in self?.onShowToday?() })
        menu.addItem(.separator())

        menu.addItem(item("Open Mochi", symbol: "macwindow") { [weak self] in self?.onOpen?() })
        menu.addItem(item("Put Mochi away", symbol: "moon.zzz") { [weak self] in self?.settings.petOn = false })

        menu.popUp(positioning: nil, at: NSPoint(x: catW / 2, y: catH + 4), in: container)
    }

    private func clip(_ s: String) -> String { s.count > 42 ? String(s.prefix(40)) + "\u{2026}" : s }

    private func dragBegan() {
        model.dragging = true
        walking = false
        dragOrigin = CGPoint(x: x, y: y)
        layout()
    }

    private func dragged(_ dx: CGFloat, _ dy: CGFloat) {
        x = dragOrigin.x + dx
        y = dragOrigin.y + dy
        clampToScreen()
        model.flip = dx < 0
        layout()
    }

    /// Drop near the bottom or top edge -> snap to it; anywhere else -> stay there.
    private func dragEnded() {
        model.dragging = false
        let s = screen
        let fracX = Double((x - s.minX) / max(1, s.width - catW))
        settings.petHomeX = max(0, min(1, fracX))

        if y - s.minY < snapDistance {
            settings.petPlace = "bottom"
            settings.petSide = "custom"
        } else if s.maxY - (y + catH + headroom) < snapDistance {
            settings.petPlace = "top"
            settings.petSide = "custom"
        } else {
            settings.petFreeY = Double((y - s.minY) / max(1, s.height - catH - headroom))
            settings.petPlace = "free"
        }
        // petPlace/petSide observers call goHome(), which lands him exactly on the spot.
        goHome()
    }

    private func say(_ text: String, seconds: Double) {
        model.line = text
        lineUntil = Date().addingTimeInterval(seconds)
        layout()
    }

    // MARK: per-frame

    private var shouldShow: Bool {
        settings.petOn && (engine.isRunning || settings.petAlways)
    }

    private func frame() {
        let now = CACurrentMediaTime()
        let dt = min(0.1, now - lastStamp)
        lastStamp = now

        guard shouldShow else {
            if panel.isVisible { panel.orderOut(nil) }
            if bubbleShown || bubble.isVisible { bubbleShown = false; bubble.orderOut(nil) }
            return
        }
        if !panel.isVisible { layout(); panel.orderFrontRegardless() }

        clock += dt
        blinkT -= dt
        if blinkT <= 0 { blinking.toggle(); blinkT = blinking ? 0.13 : Double.random(in: 1.8...5) }
        if hopT > 0 { hopT -= dt }
        if model.line != nil && Date() > lineUntil { model.line = nil; layout() }
        if model.sign != nil && Date() > signUntil { model.sign = nil; layout() }
        worryCheckT -= dt
        if worryCheckT <= 0 {
            worryCheckT = 1
            let late = settings.petReact && !engine.isRunning ? store.overdue.count : 0
            let w = late > 0
            if model.worried != w { model.worried = w }
            if w && Date() > nextWorryLine && !model.hovering && !model.dragging && model.sign == nil && model.line == nil {
                say("\(late) OVERDUE", seconds: 3.5)
                nextWorryLine = Date().addingTimeInterval(20 * 60)
            }
        }
        if model.worried {
            let d = (clock / 1.4).truncatingRemainder(dividingBy: 1)
            if abs(model.drop - d) > 0.01 { model.drop = d }
        }

        let onBreak = engine.isOnBreak
        let cheering = engine.isCheering
        let typing = engine.isFocusing
        // he works at his laptop during focus and sips cocoa on breaks, so he
        // only strolls around while the timer isn't running
        let roam = settings.petRoam && !engine.isRunning && !cheering && model.sign == nil
            && !model.hovering && !model.dragging

        if roam {
            if !walking {
                pauseT -= dt
                if pauseT <= 0 { pickTarget(); walking = true }
            } else {
                let d = targetX - x
                if abs(d) < 2 {
                    walking = false
                    pauseT = Double.random(in: 2...6)
                } else {
                    let speed = 22 + scale * 4
                    let step = min(abs(d), speed * CGFloat(dt))
                    x += d > 0 ? step : -step
                    model.flip = d < 0
                    walkT += dt
                    if walkT > 0.18 { walkT = 0; walkFrame.toggle() }
                }
            }
        } else {
            walking = false
        }

        // hovering only brings up the clock bubble; he keeps doing what he's doing
        let pose: Pose
        if model.dragging { pose = .cheer }
        else if cheering || model.sign != nil { pose = .armsUp }
        else if onBreak { pose = Int(clock * 2.2) % 2 == 0 ? .mug1 : .mug2 }
        else if typing { pose = blinking ? .laptopBlink : (Int(clock / 1.6) % 2 == 0 ? .laptop1 : .laptop2) }
        else if walking { pose = walkFrame ? .walk1 : .walk2 }
        else if blinking { pose = .blink }
        else { pose = .idle }
        if model.pose != pose { model.pose = pose }
        if !(pose == .walk1 || pose == .walk2 || pose == .idle || pose == .blink) && model.flip { model.flip = false }

        var bob: CGFloat
        if (cheering || model.sign != nil) && !model.dragging {
            bob = -abs(sin(clock * 9)) * 9           // happy little jumps
        } else if walking {
            bob = walkFrame ? -1 : 0
        } else if model.dragging {
            bob = 0
        } else if typing {
            bob = CGFloat(sin(clock * 1.8)) * 1
        } else {
            bob = CGFloat(sin(clock * (onBreak ? 1.6 : 2.8))) * 1.5
        }
        if hopT > 0 { bob -= CGFloat(sin((1 - hopT / 0.35) * .pi)) * 12 }
        let rb = bob.rounded()
        if model.bob != rb { model.bob = rb }

        if !model.dragging { layout() }
    }
}
