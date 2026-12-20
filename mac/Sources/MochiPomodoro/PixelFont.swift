import SwiftUI

/// A hand-authored 5x7 bitmap font for the big timer digits.
enum PixelFont {
    static let glyphs: [Character: [String]] = [
        "0": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
        "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
        "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
        "3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
        "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
        "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
        "6": ["..##.", ".#...", "#....", "####.", "#...#", "#...#", ".###."],
        "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
        "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
        "9": [".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.."],
        ":": ["...", ".#.", ".#.", "...", ".#.", ".#.", "..."],
        " ": ["...", "...", "...", "...", "...", "...", "..."],
    ]

    static func width(_ text: String, gap: Int = 1) -> Int {
        var w = 0
        for (i, ch) in text.enumerated() {
            w += (glyphs[ch] ?? glyphs[" "]!)[0].count
            if i < text.count - 1 { w += gap }
        }
        return w
    }
}

struct PixelText: View {
    var text: String
    var scale: CGFloat
    var color: Color
    var shadow: Color? = nil

    var body: some View {
        let w = CGFloat(PixelFont.width(text)) * scale
        let h = 7 * scale
        Canvas { ctx, _ in
            func draw(_ dx: CGFloat, _ dy: CGFloat, _ col: Color) {
                var cursor: CGFloat = 0
                for ch in text {
                    let g = PixelFont.glyphs[ch] ?? PixelFont.glyphs[" "]!
                    for (r, row) in g.enumerated() {
                        for (c, px) in row.enumerated() where px == "#" {
                            ctx.fill(Path(CGRect(x: cursor + CGFloat(c) * scale + dx,
                                                 y: CGFloat(r) * scale + dy,
                                                 width: scale, height: scale)), with: .color(col))
                        }
                    }
                    cursor += CGFloat(g[0].count + 1) * scale
                }
            }
            if let shadow { draw(scale * 0.5, scale * 0.5, shadow) }
            draw(0, 0, color)
        }
        .frame(width: w + scale, height: h + scale)
        .accessibilityLabel(text)
    }
}
