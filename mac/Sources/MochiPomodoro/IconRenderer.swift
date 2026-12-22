import SwiftUI
import AppKit

/// Renders the app icon set from the real sprite code, so the Dock icon is
/// always exactly the cat in the app. Used by build.sh via `--render-icon`.
enum IconRenderer {
    @MainActor
    static func render(to dir: String) {
        let specs: [(String, Int)] = [
            ("icon_16x16", 16), ("icon_16x16@2x", 32),
            ("icon_32x32", 32), ("icon_32x32@2x", 64),
            ("icon_128x128", 128), ("icon_128x128@2x", 256),
            ("icon_256x256", 256), ("icon_256x256@2x", 512),
            ("icon_512x512", 512), ("icon_512x512@2x", 1024),
        ]
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let theme = Theme.named("mocha")
        let pal = theme.spritePalette(cat: "blue")

        for (name, px) in specs {
            let size = CGFloat(px)
            let raw = size * 0.70 / CGFloat(Sprite.W)
            let scale = px >= 64 ? floor(raw) : raw
            let view = ZStack {
                RoundedRectangle(cornerRadius: size * 0.2, style: .continuous)
                    .fill(theme.bgC)
                    .overlay(RoundedRectangle(cornerRadius: size * 0.2, style: .continuous)
                        .strokeBorder(theme.panel2C, lineWidth: max(1, size * 0.02)))
                    .padding(size * 0.08)
                SpriteView(mascot: "cat", pose: .idle, palette: pal, scale: scale)
                    .offset(y: size * 0.02)
            }
            .frame(width: size, height: size)

            let r = ImageRenderer(content: view)
            r.scale = 1
            guard let cg = r.cgImage else { continue }
            let rep = NSBitmapImageRep(cgImage: cg)
            if let data = rep.representation(using: .png, properties: [:]) {
                try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent(name + ".png"))
            }
        }
    }
}

/// Dev aid: `Mochi --render-preview <dir>` writes a contact sheet of every
/// mascot and pose plus the hover bubble's dial, so visuals can be checked
/// without driving the UI.
enum PreviewRenderer {
    @MainActor
    static func render(to dir: String) {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let theme = Theme.named("mocha")

        let sheet = VStack(alignment: .leading, spacing: 14) {
            ForEach(Sprite.mascots) { m in
                HStack(spacing: 14) {
                    Text(m.name.uppercased()).font(monoFont(11, .bold)).foregroundStyle(theme.inkC).frame(width: 56, alignment: .leading)
                    ForEach([Pose.idle, .blink, .walk1, .clock, .armsUp, .mug1, .mug2, .laptop1, .laptop2, .laptopBlink], id: \.self) { p in
                        SpriteView(mascot: m.id, pose: p, palette: theme.spritePalette(cat: "blue"), scale: 4)
                    }
                }
            }
        }
        .padding(20)
        .background(theme.bgC)
        save(sheet, "\(dir)/mascots.png")

        let dials = HStack(spacing: 18) {
            ForEach([1.0, 0.75, 0.4, 0.1], id: \.self) { f in
                VStack(spacing: 6) {
                    DialView(fraction: f, fill: theme.phaseColor(.focus), palette: theme.spritePalette(cat: "blue"), size: 90)
                    Text("\(Int(f * 100))%").font(monoFont(10)).foregroundStyle(theme.inkDimC)
                }
            }
        }
        .padding(20)
        .background(theme.panelC)
        save(dials, "\(dir)/dials.png")

        let settings = AppSettings()
        let engine = PomodoroEngine(settings: settings)
        let quiet = PetModel()
        let cheer = PetModel(); cheer.line = "NICE!"
        let sign = PetModel(); sign.sign = "GOOD JOB!"; sign.signAt = Date().addingTimeInterval(-2)
        // sample tasks in a throwaway file, never the real one
        let sample = TaskStore(fileURL: URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("mochi-preview-\(UUID()).json"))
        let calc = sample.addSubject("Calculus", color: "blue")
        let cs = sample.addSubject("CS 314", color: "mauve")
        let today = Calendar.current.startOfDay(for: Date())
        let hw = sample.addTask("Problem set 7: integration by parts", subject: calc.id, due: today)
        sample.addTask("Read chapter 5", subject: calc.id, due: Calendar.current.date(byAdding: .day, value: 3, to: today))
        sample.addTask("Linked list lab", subject: cs.id, due: Calendar.current.date(byAdding: .day, value: -1, to: today))
        sample.addTask("Email TA about regrade", subject: cs.id, status: .done)
        sample.addTask("Laundry")
        sample.activate(hw.id)
        sample.logFocus(minutes: 25)
        let empty = TaskStore(fileURL: URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("mochi-preview-\(UUID()).json"))
        let bubbles = HStack(alignment: .bottom, spacing: 18) {
            BubbleView(model: quiet, settings: settings, engine: engine, store: sample)
            BubbleView(model: quiet, settings: settings, engine: engine, store: empty)
            BubbleView(model: cheer, settings: settings, engine: engine, store: sample)
            BubbleView(model: sign, settings: settings, engine: engine, store: sample)
            ForEach([Phase.short, .focus], id: \.self) { ph in
                VStack(spacing: -4) {
                    PhaseSign(phase: ph, age: 2, theme: settings.themeValue).fixedSize()
                    SpriteView(mascot: "cat", pose: .armsUp, palette: settings.themeValue.spritePalette(cat: "blue"), scale: 4)
                }
            }
        }
        .padding(20)
        .background(settings.themeValue.bgC)
        save(bubbles, "\(dir)/bubble.png")

        let board = Workspace(filter: .all, mode: .constant(.table), editing: .constant(nil))
            .environmentObject(settings)
            .environmentObject(sample)
            .padding(20)
            .frame(width: 900, height: 600)
            .background(settings.themeValue.bgC)
            .foregroundStyle(settings.themeValue.inkC)
        save(board, "\(dir)/tasks.png")

        let focus = HStack(spacing: 0) {
            AppSidebar(page: .constant(.focus), openSettings: {})
                .frame(width: 224).background(settings.themeValue.bg2C)
            FocusPage().padding(.horizontal, 36).padding(.top, 38)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .environmentObject(settings).environmentObject(engine).environmentObject(sample)
        .frame(width: 980, height: 800)
        .background(settings.themeValue.bgC)
        .foregroundStyle(settings.themeValue.inkC)
        save(focus, "\(dir)/focus.png")

        let furs = HStack(spacing: 10) {
            ForEach(Theme.catColors, id: \.self) { c in
                SpriteView(mascot: "cat", pose: .idle, palette: theme.spritePalette(cat: c), scale: 3)
            }
        }
        .padding(16)
        .background(theme.bgC)
        save(furs, "\(dir)/furs.png")
    }

    @MainActor
    private static func save<V: View>(_ v: V, _ path: String) {
        let r = ImageRenderer(content: v)
        r.scale = 2
        guard let cg = r.cgImage,
              let data = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else { return }
        try? data.write(to: URL(fileURLWithPath: path))
    }
}
