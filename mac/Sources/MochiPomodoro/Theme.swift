import SwiftUI

private func rgb(_ hex: String) -> (Double, Double, Double) {
    var s = hex
    if s.hasPrefix("#") { s.removeFirst() }
    let v = UInt32(s, radix: 16) ?? 0
    return (Double((v >> 16) & 0xff) / 255, Double((v >> 8) & 0xff) / 255, Double(v & 0xff) / 255)
}

extension Color {
    init(hex: String) {
        let (r, g, b) = rgb(hex)
        self.init(red: r, green: g, blue: b)
    }

    /// Linear blend between two hex colours.
    static func mix(_ a: String, _ b: String, _ t: Double) -> Color {
        let A = rgb(a), B = rgb(b)
        return Color(red: A.0 + (B.0 - A.0) * t, green: A.1 + (B.1 - A.1) * t, blue: A.2 + (B.2 - A.2) * t)
    }
}

struct Theme: Identifiable, Equatable {
    let id: String
    let name: String
    let isDark: Bool
    let bg, bg2, panel, panel2, ink, inkDim, border, accent, focus, short, long, dot: String
    let accents: [String: String]

    var bgC: Color { Color(hex: bg) }
    var bg2C: Color { Color(hex: bg2) }
    var panelC: Color { Color(hex: panel) }
    var panel2C: Color { Color(hex: panel2) }
    var inkC: Color { Color(hex: ink) }
    var inkDimC: Color { Color(hex: inkDim) }
    var borderC: Color { Color(hex: border) }
    var accentC: Color { Color(hex: accent) }
    var dotC: Color { Color(hex: dot) }

    func phaseColor(_ p: Phase) -> Color {
        switch p {
        case .focus: return Color(hex: focus)
        case .short: return Color(hex: short)
        case .long: return Color(hex: long)
        }
    }

    /// Flat sprite palette: fur from the chosen accent, outline and shadow derived from it.
    func spritePalette(cat: String) -> [Character: Color] {
        let fur = accents[cat] ?? accents["blue"]!
        let pinkFur = cat == "pink"
        let pink = accents["pink"]!, red = accents["red"]!
        return [
            "o": .mix(fur, border, 0.72),
            "b": Color(hex: fur),
            "B": Color(hex: fur),                     // raised arm
            "W": .mix(fur, "#ffffff", 0.72),          // raised paw
            "d": .mix(fur, border, 0.22),
            "w": .mix(fur, "#ffffff", 0.72),
            "i": pinkFur ? .mix(red, fur, 0.25) : Color(hex: pink),
            "p": .mix(pinkFur ? red : pink, fur, 0.4),
            "n": Color(hex: pinkFur ? red : pink),
            "e": Color(hex: border),
            "a": Color(hex: cat == "peach" ? red : (accents["peach"] ?? red)),
            "c": Color(hex: accents["yellow"]!),
            "C": Color(hex: "#fdf6e3"),
            "k": Color(hex: border),
            // laptop
            "L": .mix("#ffffff", border, 0.42),
            "J": .mix("#ffffff", border, 0.22),
            "K": .mix("#ffffff", border, 0.62),
            "S": .mix(accents["teal"] ?? "#94e2d5", "#ffffff", 0.45),
            "T": .mix(accents["teal"] ?? "#94e2d5", border, 0.35),
            // cocoa mug + steam
            "m": Color(hex: mugHex(cat)),
            "M": .mix(mugHex(cat), border, 0.4),
            "q": .mix(accents["peach"] ?? red, border, 0.5),
            "s": .mix("#ffffff", fur, 0.15),
        ]
    }

    private func mugHex(_ cat: String) -> String {
        accents[["green", "teal"].contains(cat) ? "peach" : "green"] ?? "#a6e3a1"
    }

    static let catColors = ["blue", "mauve", "pink", "green", "peach", "yellow", "teal", "cream"]

    static let all: [Theme] = [
        Theme(id: "mocha", name: "Catppuccin Mocha", isDark: true,
              bg: "#1e1e2e", bg2: "#181825", panel: "#313244", panel2: "#45475a",
              ink: "#cdd6f4", inkDim: "#a6adc8", border: "#11111b", accent: "#cba6f7",
              focus: "#f38ba8", short: "#a6e3a1", long: "#89b4fa", dot: "#45475a",
              accents: ["pink": "#f5c2e7", "mauve": "#cba6f7", "blue": "#89b4fa", "green": "#a6e3a1",
                        "peach": "#fab387", "yellow": "#f9e2af", "teal": "#94e2d5", "cream": "#f5e0dc", "red": "#eba0ac"]),
        Theme(id: "macchiato", name: "Catppuccin Macchiato", isDark: true,
              bg: "#24273a", bg2: "#1e2030", panel: "#363a4f", panel2: "#494d64",
              ink: "#cad3f5", inkDim: "#a5adcb", border: "#181926", accent: "#c6a0f6",
              focus: "#ed8796", short: "#a6da95", long: "#8aadf4", dot: "#494d64",
              accents: ["pink": "#f5bde6", "mauve": "#c6a0f6", "blue": "#8aadf4", "green": "#a6da95",
                        "peach": "#f5a97f", "yellow": "#eed49f", "teal": "#8bd5ca", "cream": "#f4dbd6", "red": "#ee99a0"]),
        Theme(id: "frappe", name: "Catppuccin Frapp\u{e9}", isDark: true,
              bg: "#303446", bg2: "#292c3c", panel: "#414559", panel2: "#51576d",
              ink: "#c6d0f5", inkDim: "#a5adce", border: "#232634", accent: "#ca9ee6",
              focus: "#e78284", short: "#a6d189", long: "#8caaee", dot: "#51576d",
              accents: ["pink": "#f4b8e4", "mauve": "#ca9ee6", "blue": "#8caaee", "green": "#a6d189",
                        "peach": "#ef9f76", "yellow": "#e5c890", "teal": "#81c8be", "cream": "#f2d5cf", "red": "#ea999c"]),
        Theme(id: "latte", name: "Catppuccin Latte", isDark: false,
              bg: "#eff1f5", bg2: "#e6e9ef", panel: "#ffffff", panel2: "#e6e9ef",
              ink: "#4c4f69", inkDim: "#6c6f85", border: "#4c4f69", accent: "#8839ef",
              focus: "#d20f39", short: "#40a02b", long: "#1e66f5", dot: "#ccd0da",
              accents: ["pink": "#ea76cb", "mauve": "#8839ef", "blue": "#1e66f5", "green": "#40a02b",
                        "peach": "#fe640b", "yellow": "#df8e1d", "teal": "#179299", "cream": "#dc8a78", "red": "#e64553"]),
        Theme(id: "cotton", name: "Cotton Candy", isDark: false,
              bg: "#ffe3ef", bg2: "#ffc9e0", panel: "#fff6fa", panel2: "#ffe9f3",
              ink: "#4a2436", inkDim: "#9a6c84", border: "#4a2436", accent: "#ff8ab8",
              focus: "#ff6fa8", short: "#5fd0c5", long: "#8aa7ff", dot: "#ffd3e6",
              accents: ["pink": "#ffb3d1", "mauve": "#c9a0ff", "blue": "#8aa7ff", "green": "#8fd99f",
                        "peach": "#ffab76", "yellow": "#ffd166", "teal": "#5fd0c5", "cream": "#fff0e0", "red": "#ff7a8a"]),
        Theme(id: "starlight", name: "Starlight", isDark: true,
              bg: "#101014", bg2: "#07070a", panel: "#1b1b22", panel2: "#2a2a34",
              ink: "#f2efe6", inkDim: "#9a978c", border: "#000000", accent: "#e8c46a",
              focus: "#e8c46a", short: "#8fd4ff", long: "#c9a0ff", dot: "#2a2a34",
              accents: ["pink": "#e8948f", "mauve": "#c9a0ff", "blue": "#8fd4ff", "green": "#9bd98f",
                        "peach": "#e8a86a", "yellow": "#e8c46a", "teal": "#7fd4c4", "cream": "#f2efe6", "red": "#e06a6a"]),
    ]

    static func named(_ id: String) -> Theme { all.first { $0.id == id } ?? all[0] }
}
