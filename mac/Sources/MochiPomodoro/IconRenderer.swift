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
            let r = ImageRenderer(content: AppIconView(size: CGFloat(px), theme: theme, palette: pal))
            r.scale = 1
            guard let cg = r.cgImage else { continue }
            let rep = NSBitmapImageRep(cgImage: cg)
            if let data = rep.representation(using: .png, properties: [:]) {
                try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent(name + ".png"))
            }
        }
    }
}

/// The app icon: a soft gradient tile in the macOS icon grid, a checklist card,
/// and Mochi cheering in front of it. Small sizes drop the card so he stays readable.
struct AppIconView: View {
    var size: CGFloat
    var theme: Theme
    var palette: [Character: Color]
    var variant = 0

    var body: some View {
        let body = size * 824 / 1024
        let radius = body * 0.2237
        let detailed = size >= 64
        let tile = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let top = variant == 1 ? "#b4befe" : "#f5c2e7"
        let bottom = variant == 1 ? "#cba6f7" : "#cba6f7"
        ZStack {
            tile
                .fill(LinearGradient(colors: [Color(hex: top), Color(hex: bottom)], startPoint: .top, endPoint: .bottom))
                .overlay(tile.fill(LinearGradient(colors: [.white.opacity(0.28), .clear], startPoint: .top, endPoint: .center)))
                .overlay(tile.strokeBorder(.white.opacity(0.25), lineWidth: max(0.5, size * 0.004)))
                .frame(width: body, height: body)
                .shadow(color: .black.opacity(0.28), radius: size * 0.018, y: size * 0.01)

            if detailed { card.offset(x: body * 0.16, y: -body * 0.17) }

            let raw = (detailed ? body * 0.56 : body * 0.84) / CGFloat(Sprite.W)
            let scale = size >= 64 ? floor(raw) : raw
            SpriteView(mascot: "cat", pose: detailed ? .armsUp : .idle, palette: palette, scale: scale)
                .shadow(color: .black.opacity(detailed ? 0.18 : 0), radius: size * 0.01, y: size * 0.006)
                .offset(x: detailed ? -body * 0.15 : 0, y: detailed ? body * 0.2 : body * 0.03)
        }
        .frame(width: size, height: size)
    }

    private var card: some View { Self.card(w: size * 0.42, theme: theme) }

    /// A little to-do card: two ticked rows, one open.
    static func card(w: CGFloat, theme: Theme, shadow: Bool = true) -> some View {
        let size = w / 0.42, h = w * 0.46 / 0.42
        let green = Color(hex: theme.accents["green"] ?? "#a6e3a1")
        let ink = Color(hex: "#4c4f69")
        return VStack(alignment: .leading, spacing: h * 0.11) {
            ForEach(0..<3, id: \.self) { i in
                HStack(spacing: w * 0.08) {
                    ZStack {
                        if i < 2 {
                            Circle().fill(green)
                            Image(systemName: "checkmark").font(.system(size: w * 0.1, weight: .black)).foregroundStyle(.white)
                        } else {
                            Circle().strokeBorder(ink.opacity(0.35), lineWidth: w * 0.025)
                        }
                    }
                    .frame(width: w * 0.17, height: w * 0.17)
                    Capsule().fill(ink.opacity(i < 2 ? 0.18 : 0.32))
                        .frame(width: w * (i == 1 ? 0.42 : 0.55), height: w * 0.065)
                }
            }
        }
        .padding(w * 0.13)
        .frame(width: w, height: h, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: w * 0.12, style: .continuous).fill(Color(hex: "#fdfcff")))
        .shadow(color: Color(hex: "#4c4f69").opacity(shadow ? 0.25 : 0), radius: size * 0.02, y: size * 0.012)
        .rotationEffect(.degrees(6))
    }
}

/// Writes a layered Icon Composer icon (`AppIcon.icon`): the gradient lives in
/// icon.json as the fill, the card and Mochi are separate transparent layers.
/// macOS builds its default, dark, clear and tinted looks from these layers.
enum LayeredIcon {
    @MainActor
    static func render(to dir: String) {
        let fm = FileManager.default
        let assets = (dir as NSString).appendingPathComponent("Assets")
        try? fm.removeItem(atPath: dir)
        try? fm.createDirectory(atPath: assets, withIntermediateDirectories: true)
        let theme = Theme.named("mocha")
        let pal = theme.spritePalette(cat: "blue")
        let side: CGFloat = 1024

        let card = AppIconView.card(w: side * 0.52, theme: theme, shadow: false)
            .offset(x: side * 0.16, y: -side * 0.17)
            .frame(width: side, height: side)
        let scale = floor(side * 0.56 / CGFloat(Sprite.W))
        let cat = SpriteView(mascot: "cat", pose: .armsUp, palette: pal, scale: scale)
            .offset(x: -side * 0.15, y: side * 0.2)
            .frame(width: side, height: side)

        // tinted looks keep only lightness, so this Mochi is near-white with a
        // firm outline: he reads as a bright shape on the tint
        var mono = pal
        for (k, hex) in ["b": "#f6f6fa", "B": "#f6f6fa", "W": "#ffffff", "w": "#ffffff", "d": "#cfcfdb",
                         "o": "#5c5c6e", "e": "#24242c", "k": "#24242c", "i": "#e2e2ea", "p": "#e2e2ea", "n": "#9a9aa8"] {
            mono[Character(k)] = Color(hex: hex)
        }
        let catMono = SpriteView(mascot: "cat", pose: .armsUp, palette: mono, scale: scale)
            .offset(x: -side * 0.15, y: side * 0.2)
            .frame(width: side, height: side)

        save(card, (assets as NSString).appendingPathComponent("card.png"))
        save(cat, (assets as NSString).appendingPathComponent("mochi.png"))
        save(catMono, (assets as NSString).appendingPathComponent("mochi-tinted.png"))
        try? json.write(toFile: (dir as NSString).appendingPathComponent("icon.json"), atomically: true, encoding: .utf8)
    }

    @MainActor
    private static func save<V: View>(_ v: V, _ path: String) {
        let r = ImageRenderer(content: v)
        r.scale = 1
        guard let cg = r.cgImage,
              let data = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else { return }
        try? data.write(to: URL(fileURLWithPath: path))
    }

    /// Pink to mauve fill; the card is glass, Mochi stays solid so his pixels stay crisp.
    static let json = """
    {
      "fill" : {
        "linear-gradient" : [
          "srgb:0.96078,0.76078,0.90588,1.00000",
          "srgb:0.79608,0.65098,0.96863,1.00000"
        ]
      },
      "groups" : [
        {
          "layers" : [
            {
              "glass" : false,
              "image-name-specializations" : [
                {
                  "value" : "mochi.png"
                },
                {
                  "appearance" : "tinted",
                  "value" : "mochi-tinted.png"
                }
              ],
              "name" : "mochi"
            }
          ],
          "shadow" : {
            "kind" : "neutral",
            "opacity" : 0.5
          },
          "translucency" : {
            "enabled" : false,
            "value" : 0.5
          }
        },
        {
          "layers" : [
            {
              "glass" : true,
              "image-name" : "card.png",
              "name" : "card"
            }
          ],
          "shadow" : {
            "kind" : "neutral",
            "opacity" : 0.5
          },
          "translucency" : {
            "enabled" : true,
            "value" : 0.3
          }
        }
      ],
      "supported-platforms" : {
        "squares" : "shared"
      }
    }

    """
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

        let pal = theme.spritePalette(cat: "blue")
        let icons = VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 20) {
                AppIconView(size: 512, theme: theme, palette: pal, variant: 0)
                AppIconView(size: 512, theme: theme, palette: pal, variant: 1)
            }
            HStack(alignment: .bottom, spacing: 20) {
                ForEach([256, 128, 64, 32, 16], id: \.self) { px in
                    AppIconView(size: CGFloat(px), theme: theme, palette: pal, variant: 0)
                }
            }
        }
        .padding(24)
        .background(Color(hex: "#e6e9ef"))
        let r = ImageRenderer(content: icons)
        r.scale = 1
        if let cg = r.cgImage, let data = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: "\(dir)/icons.png"))
        }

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
