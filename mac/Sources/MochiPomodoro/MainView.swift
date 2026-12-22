import AppKit
import SwiftUI

/// The main window: one sidebar, and either the focus timer or a task list.
struct MainView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var engine: PomodoroEngine
    @EnvironmentObject var store: TaskStore
    @State private var showSettings = false
    @State private var editing: UUID?
    @AppStorage("appPage") private var page: AppPage = .tasks(.today)
    @AppStorage("tasksView") private var mode: TaskViewMode = .table

    private var theme: Theme { settings.themeValue }

    var body: some View {
        HStack(spacing: 0) {
            AppSidebar(page: $page, openSettings: { showSettings = true })
                .frame(width: 224)
                .background(theme.bg2C)
            Rectangle().fill(theme.lineC).frame(width: 1)
            Group {
                switch page {
                case .focus:
                    FocusPage()
                case .tasks(let f):
                    Workspace(filter: f, mode: $mode, editing: $editing)
                }
            }
            .padding(.leading, 36).padding(.trailing, 30)
            .padding(.top, 38).padding(.bottom, 18)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .ignoresSafeArea()
        .frame(minWidth: 780, maxWidth: .infinity, minHeight: 720, maxHeight: .infinity, alignment: .top)
        .background(theme.bgC)
        .foregroundStyle(theme.inkC)
        .font(ui(13))
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(.space) {
            guard shortcutsLive else { return .ignored }
            engine.toggle(); return .handled
        }
        .onKeyPress(characters: .init(charactersIn: "rRsS")) { press in
            guard shortcutsLive else { return .ignored }
            switch press.characters.lowercased() {
            case "r": engine.reset()
            case "s": engine.skip()
            default: return .ignored
            }
            return .handled
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(settings)
                .environmentObject(engine)
        }
        .sheet(item: Binding(get: { editing.map(EditID.init) }, set: { editing = $0?.id })) { e in
            TaskDetailView(taskID: e.id) { editing = nil }
                .environmentObject(settings)
                .environmentObject(store)
        }
        .onChange(of: store.subjects) { _, subs in
            if case .tasks(.subject(let id)) = page, !subs.contains(where: { $0.id == id }) { page = .tasks(.all) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openSettings)) { _ in showSettings = true }
        .onReceive(NotificationCenter.default.publisher(for: .showPage)) { n in
            if let p = n.object as? AppPage { page = p }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openTask)) { n in
            if let id = n.object as? UUID { editing = id }
        }
        .preferredColorScheme(theme.isDark ? .dark : .light)
    }

    /// Single-key shortcuts only work on the focus page, and never while
    /// you're typing in a text field (the field gets every letter).
    private var shortcutsLive: Bool {
        guard page == .focus else { return false }
        return !(NSApp.keyWindow?.firstResponder is NSText)
    }

    private struct EditID: Identifiable { let id: UUID }
}

// MARK: - Focus page

struct FocusPage: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var engine: PomodoroEngine
    @EnvironmentObject var store: TaskStore

    private var theme: Theme { settings.themeValue }
    private var phaseC: Color { theme.phaseColor(engine.phase) }
    private var gold: Color { Color(hex: theme.accents["yellow"] ?? theme.accent) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "timer").font(.system(size: 22)).foregroundStyle(theme.inkDimC)
                Text("Focus").font(ui(28, .bold))
                Spacer()
            }
            .padding(.top, 4)
            goalLine.padding(.top, 8)

            VStack(spacing: 14) {
                card
                stats
            }
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
            .padding(.top, 20)
            Spacer(minLength: 0)
        }
    }

    /// Today's blocks against the daily goal, plus the streak.
    private var goalLine: some View {
        let goal = max(1, settings.dailyGoal)
        let met = settings.todayCount >= goal
        let streak = settings.liveStreak
        return HStack(spacing: 10) {
            SlimBar(fraction: Double(settings.todayCount) / Double(goal), color: met ? gold : phaseC, theme: theme, height: 5)
                .frame(width: 160)
            Text(met ? "Daily goal met \u{2014} nice." : "\(settings.todayCount) of \(goal) blocks today")
                .font(ui(12)).foregroundStyle(theme.inkDimC)
            if streak > 0 {
                Pill(text: "\u{2605} \(streak)-day streak", color: gold, theme: theme)
                    .help(settings.goalMetToday ? "Daily goal met \(streak) day\(streak == 1 ? "" : "s") in a row"
                          : "Hit today's goal to keep your \(streak)-day streak")
            }
            Spacer()
        }
    }

    private var card: some View {
        VStack(spacing: 16) {
            phasePicker
            StageCat(scale: 5)
            VStack(spacing: 10) {
                Text(PomodoroEngine.format(engine.remaining))
                    .font(.system(size: 76, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(phaseC)
                    .contentTransition(.numericText())
                SlimBar(fraction: 1 - engine.fraction, color: phaseC, theme: theme, height: 6)
                    .frame(maxWidth: 360)
                rounds
            }
            controls
            Rectangle().fill(theme.lineC).frame(height: 1)
            HStack(spacing: 12) {
                Text("Working on").font(ui(12)).foregroundStyle(theme.inkDimC)
                ActiveTaskPicker()
            }
        }
        .padding(22)
        .background(RoundedRectangle(cornerRadius: 14).fill(theme.bg2C))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(theme.lineC, lineWidth: 1))
    }

    /// Focus / Short break / Long break, as a soft segmented control.
    private var phasePicker: some View {
        HStack(spacing: 2) {
            ForEach([Phase.focus, .short, .long], id: \.self) { p in
                let on = engine.phase == p
                Button { engine.setPhase(p) } label: {
                    Text(p.title)
                        .font(ui(12.5, on ? .semibold : .regular))
                        .foregroundStyle(on ? theme.inkC : theme.inkDimC)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 6).fill(on ? theme.phaseColor(p).opacity(theme.isDark ? 0.26 : 0.2) : .clear))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 8).fill(theme.hoverC))
        .frame(maxWidth: 380)
    }

    private var rounds: some View {
        HStack(spacing: 6) {
            ForEach(0..<settings.roundsPerSet, id: \.self) { i in
                Circle()
                    .fill(i < engine.completedInSet ? phaseC : theme.inkC.opacity(0.12))
                    .frame(width: 7, height: 7)
            }
            Text("\(engine.completedInSet) of \(settings.roundsPerSet) until a long break")
                .font(ui(11)).foregroundStyle(theme.inkDimC)
                .padding(.leading, 4)
        }
    }

    private var controls: some View {
        HStack(spacing: 8) {
            Button { engine.toggle() } label: {
                Label(engine.isRunning ? "Pause" : (engine.remaining <= 0 ? "Next" : "Start"),
                      systemImage: engine.isRunning ? "pause.fill" : "play.fill")
                    .font(ui(13.5, .semibold))
                    .foregroundStyle(theme.isDark ? theme.borderC : .white)
                    .frame(width: 120)
                    .padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 8).fill(phaseC))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Start / pause (space)")
            softButton("Reset", "arrow.counterclockwise", help: "Reset (R)") { engine.reset() }
            softButton("Skip", "forward.end.fill", help: "Skip (S)") { engine.skip() }
        }
    }

    private func softButton(_ title: String, _ icon: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(ui(13))
                .foregroundStyle(theme.inkC)
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 8).fill(theme.hoverC))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(theme.lineC, lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private var stats: some View {
        HStack(spacing: 0) {
            stat("\(settings.todayCount)", "blocks today")
            stat("\(settings.todayMinutes)", "minutes focused")
            stat("\(store.tasks.filter { $0.completed.map { TaskStore.day($0) == TaskStore.today } ?? false }.count)", "tasks done today")
            stat("\(settings.totalCount)", "blocks all time")
        }
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 12).strokeBorder(theme.lineC, lineWidth: 1))
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(ui(18, .semibold)).monospacedDigit()
            Text(label).font(ui(11)).foregroundStyle(theme.inkDimC)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The big pet on the focus card: blinks, bobs, sips cocoa on breaks, cheers on finish.
struct StageCat: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var engine: PomodoroEngine
    var scale: CGFloat = 6

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let cheering = engine.isCheering
            let onBreak = engine.isOnBreak
            let typing = engine.isFocusing
            let blinking = t.truncatingRemainder(dividingBy: 3.7) < 0.14
            let pose: Pose = cheering ? .armsUp
                : onBreak ? (Int(t * 2.2) % 2 == 0 ? .mug1 : .mug2)
                : typing ? (blinking ? .laptopBlink : (Int(t / 1.6) % 2 == 0 ? .laptop1 : .laptop2))
                : blinking ? .blink : .idle
            let bob = cheering ? -abs(sin(t * 9)) * 9
                : typing ? sin(t * 1.8) * 1.2
                : sin(t * (onBreak ? 1.6 : 2.6)) * 2.2
            let theme = settings.themeValue
            SpriteView(mascot: settings.mascot, pose: pose, palette: theme.spritePalette(cat: settings.catColor),
                       scale: scale)
                .offset(y: bob.rounded())
                .frame(height: CGFloat(Sprite.H) * scale)
                .overlay(alignment: .top) {
                    if cheering {
                        PhaseSign(phase: engine.announcePhase, age: engine.announceAge, theme: theme)
                            .fixedSize()
                            .scaleEffect(0.8, anchor: .bottom)
                            .offset(y: -40)
                    }
                }
                .padding(.top, 18)
        }
    }
}

extension Notification.Name {
    static let openSettings = Notification.Name("mochi.openSettings")
    static let showPage = Notification.Name("mochi.showPage")
    static let quickCapture = Notification.Name("mochi.quickCapture")
    static let openTask = Notification.Name("mochi.openTask")
}
