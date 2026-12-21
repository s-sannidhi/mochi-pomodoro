import AppKit
import SwiftUI

enum Page: String { case timer, tasks }

struct MainView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var engine: PomodoroEngine
    @EnvironmentObject var store: TaskStore
    @State private var showSettings = false
    @AppStorage("page") private var page: Page = .timer

    private var theme: Theme { settings.themeValue }
    private var phaseC: Color { theme.phaseColor(engine.phase) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            if page == .timer {
                VStack(alignment: .leading, spacing: 16) {
                    modeTabs
                    card
                    statline
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            } else {
                TasksPage()
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 34)
        .padding(.bottom, 22)
        .frame(minWidth: 760, maxWidth: .infinity, minHeight: 760, maxHeight: .infinity, alignment: .top)
        .background(theme.bgC)
        .foregroundStyle(theme.inkC)
        .font(mono)
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(.space) {
            guard shortcutsLive else { return .ignored }
            engine.toggle(); return .handled
        }
        .onKeyPress(characters: .init(charactersIn: "rRsS123,")) { press in
            guard shortcutsLive else { return .ignored }
            switch press.characters.lowercased() {
            case "r": engine.reset()
            case "s": engine.skip()
            case "1": engine.setPhase(.focus)
            case "2": engine.setPhase(.short)
            case "3": engine.setPhase(.long)
            case ",": showSettings = true
            default: return .ignored
            }
            return .handled
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(settings)
                .environmentObject(engine)
        }
        .onReceive(NotificationCenter.default.publisher(for: .openSettings)) { _ in showSettings = true }
        .onReceive(NotificationCenter.default.publisher(for: .showPage)) { n in
            if let p = n.object as? Page { page = p }
        }
        .preferredColorScheme(theme.isDark ? .dark : .light)
    }

    /// Single-key shortcuts only work on the timer page, and never while
    /// you're typing in a text field (the field gets every letter).
    private var shortcutsLive: Bool {
        guard page == .timer else { return false }
        return !(NSApp.keyWindow?.firstResponder is NSText)
    }

    // MARK: pieces

    private var header: some View {
        HStack(spacing: 12) {
            SpriteView(mascot: settings.mascot, pose: .idle, palette: theme.spritePalette(cat: settings.catColor), scale: 2)
            VStack(alignment: .leading, spacing: 2) {
                Text("MOCHI").font(monoFont(14, .bold)).tracking(2)
                Text("a pomodoro timer").font(monoFont(10)).foregroundStyle(theme.inkDimC)
            }
            Spacer()
            HStack(spacing: 8) {
                ForEach([Page.timer, .tasks], id: \.self) { p in
                    let on = page == p
                    Button(p == .timer ? "Timer" : "Tasks") { page = p }
                        .buttonStyle(PixelButtonStyle(fill: on ? theme.accentC : theme.panelC,
                                                      ink: on ? theme.borderC : theme.inkC,
                                                      border: theme.borderC, bold: on, padH: 14, padV: 8))
                        .help(p == .timer ? "Timer (\u{2318}1)" : "Tasks (\u{2318}2)")
                }
            }
            .padding(.trailing, 6)
            Button { showSettings = true } label: { Image(systemName: "gearshape.fill") }
                .buttonStyle(PixelButtonStyle(fill: theme.panelC, ink: theme.inkC, border: theme.borderC, padH: 11, padV: 8))
                .help("Settings (,)")
        }
    }

    private var modeTabs: some View {
        HStack(spacing: 8) {
            ForEach([Phase.focus, .short, .long], id: \.self) { p in
                let on = engine.phase == p
                Button { engine.setPhase(p) } label: {
                    Text(p.title).frame(maxWidth: .infinity)
                }
                .buttonStyle(PixelButtonStyle(fill: on ? theme.phaseColor(p) : theme.panelC,
                                              ink: on ? theme.borderC : theme.inkC,
                                              border: theme.borderC, bold: on, padV: 10))
            }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Spacer()
                StageCat()
                Spacer()
            }
            .padding(.bottom, 2)

            Text(engine.phase.title.uppercased())
                .font(monoFont(11, .bold)).tracking(3)
                .foregroundStyle(phaseC)

            PixelText(text: PomodoroEngine.format(engine.remaining), scale: 11,
                      color: phaseC, shadow: engine.isRunning ? theme.borderC : nil)

            progressBar
            rounds

            HStack(spacing: 10) {
                Button(engine.isRunning ? "Pause" : (engine.remaining <= 0 ? "Next" : "Start")) { engine.toggle() }
                    .buttonStyle(PixelButtonStyle(fill: phaseC, ink: theme.borderC, border: theme.borderC, bold: true, padH: 30))
                Button("Reset") { engine.reset() }
                    .buttonStyle(PixelButtonStyle(fill: theme.panel2C, ink: theme.inkC, border: theme.borderC))
                Button("Skip") { engine.skip() }
                    .buttonStyle(PixelButtonStyle(fill: theme.panel2C, ink: theme.inkC, border: theme.borderC))
            }
            .padding(.top, 2)

            HStack(spacing: 10) {
                Text("WORKING ON").font(monoFont(10)).tracking(1.4).foregroundStyle(theme.inkDimC)
                ActiveTaskPicker()
            }
        }
        .padding(20)
        .pixelBox(theme.panelC, theme.borderC, drop: 6)
    }

    private var progressBar: some View {
        let cells = 36
        let done = Int(((1 - engine.fraction) * Double(cells)).rounded())
        return HStack(spacing: 2) {
            ForEach(0..<cells, id: \.self) { i in
                Rectangle().fill(i < done ? phaseC : theme.dotC)
            }
        }
        .frame(height: 10)
        .padding(3)
        .background(theme.bg2C)
        .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
    }

    private var rounds: some View {
        HStack(spacing: 6) {
            ForEach(0..<settings.roundsPerSet, id: \.self) { i in
                Rectangle()
                    .fill(i < engine.completedInSet ? phaseC : theme.dotC)
                    .frame(width: 12, height: 12)
                    .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
            }
            Text("\(engine.completedInSet)/\(settings.roundsPerSet) TO LONG BREAK")
                .font(monoFont(9)).tracking(1).foregroundStyle(theme.inkDimC)
                .padding(.leading, 6)
        }
    }

    private var statline: some View {
        VStack(alignment: .leading, spacing: 12) {
            goalRow
            statRow
        }
    }

    /// Today's focus blocks against the daily goal, plus the streak.
    private var goalRow: some View {
        let goal = max(1, settings.dailyGoal)
        let met = settings.todayCount >= goal
        let gold = Color(hex: theme.accents["yellow"] ?? theme.accent)
        return HStack(spacing: 10) {
            Text("DAILY GOAL").font(monoFont(9, .bold)).tracking(1.4).foregroundStyle(theme.inkDimC)
            PixelBar(fraction: Double(settings.todayCount) / Double(goal), fill: met ? gold : phaseC,
                     theme: theme, cells: goal <= 12 ? goal * 2 : 24, height: 10)
            Text(met ? "GOAL MET!" : "\(settings.todayCount)/\(goal)")
                .font(monoFont(10, .bold)).tracking(1)
                .foregroundStyle(met ? gold : theme.inkC)
                .frame(minWidth: 64, alignment: .leading)
            let streak = settings.liveStreak
            if streak > 0 {
                Text("\u{2605} \(streak) DAY\(streak == 1 ? "" : "S")")
                    .font(monoFont(10, .bold)).tracking(1)
                    .foregroundStyle(gold)
                    .padding(.horizontal, 6).padding(.vertical, 3)
                    .overlay(Rectangle().strokeBorder(gold.opacity(0.7), lineWidth: 1.5))
                    .help(settings.goalMetToday ? "Daily goal met \(streak) day\(streak == 1 ? "" : "s") in a row"
                          : "Hit today's goal to keep your \(streak)-day streak")
            }
        }
    }

    private var statRow: some View {
        HStack(spacing: 18) {
            stat(settings.todayCount, "sessions today")
            stat(settings.todayMinutes, "min focused")
            stat(settings.totalCount, "all time")
            Spacer()
            Text("space \u{b7} r \u{b7} s \u{b7} ,").font(monoFont(9)).foregroundStyle(theme.inkDimC.opacity(0.7))
        }
    }

    private func stat(_ n: Int, _ label: String) -> some View {
        HStack(spacing: 6) {
            Text("\(n)").font(monoFont(12, .bold))
            Text(label.uppercased()).font(monoFont(9)).tracking(1).foregroundStyle(theme.inkDimC)
        }
    }
}

/// The big cat in the card: blinks, bobs, naps on breaks, cheers on finish.
struct StageCat: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var engine: PomodoroEngine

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
                       scale: 6)
                .offset(y: bob.rounded())
                .frame(height: CGFloat(Sprite.H) * 6)
                .overlay(alignment: .top) {
                    if cheering {
                        PhaseSign(phase: engine.announcePhase, age: engine.announceAge, theme: theme)
                            .fixedSize()
                            .scaleEffect(0.9, anchor: .bottom)
                            .offset(y: -44)
                    }
                }
                .padding(.top, 26)
        }
    }
}

extension Notification.Name {
    static let openSettings = Notification.Name("mochi.openSettings")
    static let showPage = Notification.Name("mochi.showPage")
}
