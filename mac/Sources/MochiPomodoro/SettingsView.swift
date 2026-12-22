import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var engine: PomodoroEngine
    @Environment(\.dismiss) private var dismiss

    private var theme: Theme { settings.themeValue }
    private var accent: Color { theme.accentC }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Settings").font(ui(16, .semibold))
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 11, weight: .semibold)).foregroundStyle(theme.inkDimC)
                }
                .buttonStyle(GhostButtonStyle(theme: theme))
                .keyboardShortcut(.cancelAction)
                .help("Close (esc)")
            }
            .padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 10)
            Rectangle().fill(theme.lineC).frame(height: 1)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    group("Focus timer", "timer") {
                        stepper("Focus length", value: $settings.focusMin, range: 1...180, unit: "min")
                        stepper("Short break", value: $settings.shortMin, range: 1...90, unit: "min")
                        stepper("Long break", value: $settings.longMin, range: 1...120, unit: "min")
                        stepper("Rounds before a long break", value: $settings.roundsPerSet, range: 2...12, unit: "")
                        stepper("Daily goal", value: $settings.dailyGoal, range: 1...24, unit: "blocks")
                        toggle("Start breaks automatically", $settings.autoBreak)
                        toggle("Start the next focus automatically", $settings.autoFocus)
                        toggle("Close the window when a session starts", $settings.hideOnStart)
                        toggle("Reopen the window when a block ends", $settings.showOnFinish)
                    }
                    group("Quick capture", "plus.circle") {
                        row("Shortcut") {
                            Picker("", selection: $settings.captureKey) {
                                ForEach(HotKey.choices) { c in Text(c.label).tag(c.id) }
                                Text("Off").tag("off")
                            }
                            .labelsHidden().frame(width: 130)
                        }
                        if HotKey.failed {
                            note("Another app already uses that shortcut. Pick a different one.", warn: true)
                        }
                        note("Press it in any app to jot down a task. Type #subject to file it and @tomorrow, @fri or @12/5 to set a due date.")
                    }
                    group("Reminders", "bell") {
                        toggle("Notify when a block ends", Binding(
                            get: { settings.notify },
                            set: { on in settings.notify = on; if on { Notifier.requestPermission() } }))
                        timeRow("Morning summary", on: $settings.remindMorning, at: $settings.morningAt)
                        timeRow("Heads-up for tomorrow", on: $settings.remindEvening, at: $settings.eveningAt)
                        note("The morning summary lists what's due and overdue. The heads-up lists what's due the next day. Both stay quiet when there's nothing to say.")
                    }
                    group("Mochi", "pawprint") {
                        mascotPicker
                        row("Fur") { catSwatches }
                        toggle("Show him on the desktop", $settings.petOn)
                        toggle("Keep him out while paused", $settings.petAlways)
                        toggle("Let him wander", $settings.petRoam)
                        toggle("Show the time when you hover", $settings.petClock)
                        toggle("React to your tasks", $settings.petReact)
                        row("Size") {
                            Slider(value: $settings.petSize, in: 2...7, step: 1).frame(width: 160).tint(accent)
                        }
                        note("Click Mochi for a quick menu: start or pause, switch tasks, tick off what you're on, or open this window.")
                    }
                    group("Position", "arrow.up.and.down.and.arrow.left.and.right") {
                        row("Hangs out on") {
                            segmented($settings.petPlace, [("bottom", "Bottom"), ("top", "Top"), ("free", "Free")])
                        }
                        if settings.petPlace != "free" {
                            row("Home spot") {
                                segmented($settings.petSide, [("left", "Left"), ("center", "Middle"), ("right", "Right")]
                                          + (settings.petSide == "custom" ? [("custom", "Mine")] : []))
                            }
                        }
                        row("Wanders") {
                            segmented($settings.petRange, [("edge", "Everywhere"), ("nearby", "Nearby")])
                        }
                        if NSScreen.screens.count > 1 {
                            row("Display") {
                                Picker("", selection: $settings.petDisplay) {
                                    Text("Main display").tag("main")
                                    ForEach(NSScreen.screens.map(\.localizedName), id: \.self) { Text($0).tag($0) }
                                }
                                .labelsHidden().frame(width: 170)
                            }
                        }
                        row("Position") { softButton("Reset") { settings.resetPetPosition() } }
                        note("Or drag Mochi anywhere. Drop him near the top or bottom edge and he walks along it; drop him anywhere else and he stays put.")
                    }
                    group("Sound", "speaker.wave.2") {
                        toggle("Alarm sound", $settings.sound)
                        row("Alarm") {
                            Picker("", selection: $settings.alarm) {
                                Text("Chime").tag("chime"); Text("Arpeggio").tag("arp")
                                Text("Bell").tag("bell"); Text("Blip").tag("blip")
                            }
                            .labelsHidden().frame(width: 120)
                        }
                        row("Volume") {
                            HStack(spacing: 10) {
                                Slider(value: $settings.volume, in: 0...1).frame(width: 130).tint(accent)
                                softButton("Test") { Chip.shared.play(settings.alarm, volume: settings.volume) }
                            }
                        }
                        toggle("Tick while running", $settings.tick)
                    }
                    group("Theme", "paintpalette") { themeSwatches }
                    group("Data", "externaldrive") {
                        row("Focus stats") { softButton("Clear", danger: true) { settings.clearStats() } }
                        row("Settings") { softButton("Restore defaults", danger: true) { settings.restoreDefaults(); engine.reset() } }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .frame(width: 520, height: 640)
        .background(theme.panelC)
        .foregroundStyle(theme.inkC)
        .font(ui(13))
        .preferredColorScheme(theme.isDark ? .dark : .light)
    }

    // MARK: building blocks

    private func group<C: View>(_ title: String, _ icon: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: icon)
                .font(ui(12, .semibold)).foregroundStyle(theme.inkDimC)
                .padding(.bottom, 6)
            content()
        }
        .padding(.vertical, 16)
        .overlay(alignment: .bottom) { Rectangle().fill(theme.lineC).frame(height: 1) }
    }

    private func row<C: View>(_ label: String, @ViewBuilder _ trailing: () -> C) -> some View {
        HStack {
            Text(label)
            Spacer(minLength: 12)
            trailing()
        }
        .padding(.vertical, 5)
    }

    private func toggle(_ label: String, _ b: Binding<Bool>) -> some View {
        row(label) { Toggle("", isOn: b).labelsHidden().toggleStyle(.switch).controlSize(.small).tint(accent) }
    }

    private func note(_ text: String, warn: Bool = false) -> some View {
        Text(text).font(ui(11.5))
            .foregroundStyle(warn ? Color(hex: theme.focus) : theme.inkDimC)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 4)
    }

    private func softButton(_ title: String, danger: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(ui(12.5))
                .foregroundStyle(danger ? Color(hex: theme.focus) : theme.inkC)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 6).fill(theme.hoverC))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(theme.lineC, lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func stepper(_ label: String, value: Binding<Int>, range: ClosedRange<Int>, unit: String) -> some View {
        row(label) {
            HStack(spacing: 6) {
                Text(unit.isEmpty ? "\(value.wrappedValue)" : "\(value.wrappedValue) \(unit)")
                    .font(ui(13)).monospacedDigit().foregroundStyle(theme.inkC)
                Stepper("", value: value, in: range).labelsHidden()
            }
        }
    }

    /// A toggle plus a time of day for a reminder.
    private func timeRow(_ label: String, on: Binding<Bool>, at: Binding<Int>) -> some View {
        row(label) {
            HStack(spacing: 10) {
                if on.wrappedValue {
                    DatePicker("", selection: Binding(
                        get: { Calendar.current.date(bySettingHour: at.wrappedValue / 60, minute: at.wrappedValue % 60, second: 0, of: Date()) ?? Date() },
                        set: { d in
                            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                            at.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
                        }), displayedComponents: .hourAndMinute)
                        .labelsHidden().datePickerStyle(.field).frame(width: 90)
                }
                Toggle("", isOn: Binding(get: { on.wrappedValue },
                                         set: { v in on.wrappedValue = v; if v { Notifier.requestPermission() } }))
                    .labelsHidden().toggleStyle(.switch).controlSize(.small).tint(accent)
            }
        }
    }

    private func segmented(_ sel: Binding<String>, _ options: [(String, String)]) -> some View {
        Picker("", selection: sel) {
            ForEach(options, id: \.0) { Text($0.1).tag($0.0) }
        }
        .labelsHidden().pickerStyle(.segmented).fixedSize()
    }

    private var mascotPicker: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
            ForEach(Sprite.mascots) { m in
                let on = settings.mascot == m.id
                Button { settings.mascot = m.id } label: {
                    VStack(spacing: 4) {
                        SpriteView(mascot: m.id, pose: .idle, palette: theme.spritePalette(cat: settings.catColor), scale: 2)
                        Text(m.name).font(ui(11, on ? .semibold : .regular))
                            .foregroundStyle(on ? theme.inkC : theme.inkDimC)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 8).fill(on ? accent.opacity(0.16) : theme.hoverC))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(on ? accent.opacity(0.8) : theme.lineC, lineWidth: 1))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.bottom, 6)
    }

    private var catSwatches: some View {
        HStack(spacing: 6) {
            ForEach(Theme.catColors, id: \.self) { name in
                let on = settings.catColor == name
                Button { settings.catColor = name } label: {
                    Circle().fill(Color(hex: theme.accents[name] ?? "#ffffff"))
                        .frame(width: 18, height: 18)
                        .padding(3)
                        .overlay(Circle().strokeBorder(on ? theme.inkC : .clear, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
                .help(name.capitalized)
            }
        }
    }

    private var themeSwatches: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)], alignment: .leading, spacing: 10) {
            ForEach(Theme.all) { t in
                let on = settings.theme == t.id
                Button { settings.theme = t.id } label: {
                    HStack(spacing: 8) {
                        SpriteView(mascot: settings.mascot, pose: .idle, palette: t.spritePalette(cat: settings.catColor), scale: 1.5)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(t.name.replacingOccurrences(of: "Catppuccin ", with: ""))
                                .font(ui(12, .semibold)).foregroundStyle(Color(hex: t.ink))
                            HStack(spacing: 3) {
                                ForEach([t.focus, t.short, t.long, t.accent], id: \.self) { c in
                                    Circle().fill(Color(hex: c)).frame(width: 8, height: 8)
                                }
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: t.bg)))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(on ? accent : theme.lineC, lineWidth: on ? 2 : 1))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
