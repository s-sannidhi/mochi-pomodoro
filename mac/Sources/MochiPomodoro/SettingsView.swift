import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var engine: PomodoroEngine
    @Environment(\.dismiss) private var dismiss

    private var theme: Theme { settings.themeValue }
    private var accent: Color { theme.phaseColor(engine.phase) }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("SETTINGS").font(monoFont(13, .bold)).tracking(3)
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark") }
                    .buttonStyle(PixelButtonStyle(fill: theme.panelC, ink: theme.inkC, border: theme.borderC, padH: 10, padV: 7))
                    .keyboardShortcut(.cancelAction)
            }
            .padding(16)
            .background(theme.panel2C)
            .overlay(alignment: .bottom) { Rectangle().fill(theme.borderC).frame(height: 2) }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    group("Timer") {
                        stepper("Focus length", value: $settings.focusMin, range: 1...180, unit: "min")
                        stepper("Short break", value: $settings.shortMin, range: 1...90, unit: "min")
                        stepper("Long break", value: $settings.longMin, range: 1...120, unit: "min")
                        stepper("Rounds before long break", value: $settings.roundsPerSet, range: 2...12, unit: "x")
                        stepper("Daily goal", value: $settings.dailyGoal, range: 1...24, unit: "blocks")
                        toggle("Auto-start breaks", $settings.autoBreak)
                        toggle("Auto-start next focus", $settings.autoFocus)
                    }
                    group("Window") {
                        toggle("Close window when a session starts", $settings.hideOnStart)
                        toggle("Reopen window when a block ends", $settings.showOnFinish)
                        note("Click Mochi on your desktop any time to bring the window back.")
                    }
                    group("Mochi") {
                        mascotPicker
                        toggle("Show him on the desktop", $settings.petOn)
                        toggle("Keep him out while paused", $settings.petAlways)
                        toggle("Let him wander", $settings.petRoam)
                        toggle("Pull out his watch on hover", $settings.petClock)
                        row("Size") {
                            Slider(value: $settings.petSize, in: 2...7, step: 1).frame(width: 150).tint(accent)
                        }
                        row("Fur") { catSwatches }
                    }
                    group("Position") {
                        row("Hangs out on") {
                            segmented($settings.petPlace, [("bottom", "Bottom"), ("top", "Top"), ("free", "Free")])
                        }
                        if settings.petPlace != "free" {
                            row("Home spot") {
                                segmented($settings.petSide, [("left", "Left"), ("center", "Mid"), ("right", "Right")]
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
                        row("Reset position") {
                            Button("Reset") { settings.resetPetPosition() }
                                .buttonStyle(PixelButtonStyle(fill: theme.panel2C, ink: theme.inkC, border: theme.borderC, padH: 10, padV: 6))
                        }
                        note("Or just drag Mochi anywhere. Drop him near the top or bottom edge and he'll walk along it; drop him anywhere else and he'll stay on that spot.")
                    }
                    group("Sound") {
                        toggle("Alarm sound", $settings.sound)
                        row("Alarm style") {
                            Picker("", selection: $settings.alarm) {
                                Text("Chime").tag("chime"); Text("Arpeggio").tag("arp")
                                Text("Bell").tag("bell"); Text("Blip").tag("blip")
                            }
                            .labelsHidden().frame(width: 120)
                        }
                        row("Volume") {
                            HStack(spacing: 10) {
                                Slider(value: $settings.volume, in: 0...1).frame(width: 120).tint(accent)
                                Button("Test") { Chip.shared.play(settings.alarm, volume: settings.volume) }
                                    .buttonStyle(PixelButtonStyle(fill: theme.panel2C, ink: theme.inkC, border: theme.borderC, padH: 10, padV: 6))
                            }
                        }
                        toggle("Ticking while running", $settings.tick)
                    }
                    group("Notifications") {
                        toggle("Notify when a block ends", Binding(
                            get: { settings.notify },
                            set: { on in
                                settings.notify = on
                                if on { Notifier.requestPermission() }
                            }))
                    }
                    group("Theme") {
                        themeSwatches
                    }
                    group("Data") {
                        row("Clear stats") {
                            Button("Clear") { settings.clearStats() }
                                .buttonStyle(PixelButtonStyle(fill: theme.phaseColor(.focus), ink: theme.borderC, border: theme.borderC, padH: 10, padV: 6))
                        }
                        row("Reset settings") {
                            Button("Restore defaults") { settings.restoreDefaults(); engine.reset() }
                                .buttonStyle(PixelButtonStyle(fill: theme.phaseColor(.focus), ink: theme.borderC, border: theme.borderC, padH: 10, padV: 6))
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
        }
        .frame(width: 480, height: 600)
        .background(theme.panelC)
        .foregroundStyle(theme.inkC)
        .font(monoFont(12))
        .preferredColorScheme(theme.isDark ? .dark : .light)
    }

    // MARK: building blocks

    private func group<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased()).font(monoFont(10, .bold)).tracking(3).foregroundStyle(theme.accentC)
                .padding(.bottom, 6)
            content()
        }
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.panel2C).frame(height: 2)
        }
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
        row(label) { PixelToggle(isOn: b, theme: theme, accent: accent) }
    }

    private func note(_ text: String) -> some View {
        Text(text).font(monoFont(10)).foregroundStyle(theme.inkDimC).padding(.top, 2)
    }

    private func stepper(_ label: String, value: Binding<Int>, range: ClosedRange<Int>, unit: String) -> some View {
        row(label) {
            HStack(spacing: 4) {
                Button("\u{2212}") { value.wrappedValue = max(range.lowerBound, value.wrappedValue - 1) }
                    .buttonStyle(PixelButtonStyle(fill: theme.panel2C, ink: theme.inkC, border: theme.borderC, padH: 8, padV: 4))
                Text("\(value.wrappedValue)")
                    .font(monoFont(12, .bold))
                    .frame(width: 40, height: 26)
                    .background(theme.bg2C)
                    .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
                Text(unit).font(monoFont(9)).foregroundStyle(theme.inkDimC).frame(width: 24)
                Button("+") { value.wrappedValue = min(range.upperBound, value.wrappedValue + 1) }
                    .buttonStyle(PixelButtonStyle(fill: theme.panel2C, ink: theme.inkC, border: theme.borderC, padH: 8, padV: 4))
            }
        }
    }

    /// Pixel segmented control.
    private func segmented(_ sel: Binding<String>, _ options: [(String, String)]) -> some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.0) { opt in
                let on = sel.wrappedValue == opt.0
                Button { sel.wrappedValue = opt.0 } label: {
                    Text(opt.1.uppercased())
                        .font(monoFont(9, on ? .bold : .regular)).tracking(1)
                        .foregroundStyle(on ? theme.borderC : theme.inkC)
                        .padding(.horizontal, 9).padding(.vertical, 6)
                        .background(on ? accent : theme.bg2C)
                }
                .buttonStyle(.plain)
                .overlay(alignment: .trailing) { Rectangle().fill(theme.borderC).frame(width: 2) }
            }
        }
        .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
    }

    private var mascotPicker: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
            ForEach(Sprite.mascots) { m in
                let on = settings.mascot == m.id
                Button { settings.mascot = m.id } label: {
                    VStack(spacing: 4) {
                        SpriteView(mascot: m.id, pose: .idle, palette: theme.spritePalette(cat: settings.catColor), scale: 2)
                        Text(m.name.uppercased()).font(monoFont(9, on ? .bold : .regular)).tracking(1)
                            .foregroundStyle(on ? theme.inkC : theme.inkDimC)
                    }
                    .padding(6)
                    .frame(maxWidth: .infinity)
                    .background(on ? theme.panel2C : theme.bg2C)
                    .overlay(Rectangle().strokeBorder(on ? accent : theme.borderC, lineWidth: 2))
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
                    Rectangle().fill(Color(hex: theme.accents[name] ?? "#ffffff"))
                        .frame(width: 22, height: 22)
                        .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
                        .padding(2)
                        .overlay(Rectangle().strokeBorder(on ? theme.inkC : .clear, lineWidth: 2))
                }
                .buttonStyle(.plain)
                .help(name)
            }
        }
    }

    private var themeSwatches: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 10)], alignment: .leading, spacing: 10) {
            ForEach(Theme.all) { t in
                let on = settings.theme == t.id
                Button { settings.theme = t.id } label: {
                    HStack(spacing: 8) {
                        SpriteView(mascot: settings.mascot, pose: .idle, palette: t.spritePalette(cat: settings.catColor), scale: 1.5)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(t.name.replacingOccurrences(of: "Catppuccin ", with: ""))
                                .font(monoFont(10, .bold)).foregroundStyle(Color(hex: t.ink))
                            HStack(spacing: 2) {
                                ForEach([t.focus, t.short, t.long, t.accent], id: \.self) { c in
                                    Rectangle().fill(Color(hex: c)).frame(width: 10, height: 6)
                                }
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(8)
                    .background(Color(hex: t.bg))
                    .overlay(Rectangle().strokeBorder(on ? theme.inkC : theme.borderC, lineWidth: on ? 3 : 2))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
