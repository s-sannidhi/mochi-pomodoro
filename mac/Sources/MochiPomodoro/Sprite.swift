import SwiftUI

/// Every mascot shares these poses. Only the base sprite is hand-drawn; the
/// rest are derived from it (see `Sprite.build`).
enum Pose: String, CaseIterable {
    case idle, blink, walk1, walk2, sleep, cheer, clock, armsUp, mug1, mug2, laptop1, laptop2, laptopBlink
}

/// A desk buddy: one hand-authored base grid plus where its face and paws sit,
/// so poses can be generated. Only the fill is drawn by hand; the outline is
/// traced automatically so it always hugs the shape.
///
/// Keys: b fur, d fur shadow, w cream, i inner ear, p blush, n nose,
///       a beak/feet, C bright white, e eyes/mouth,
///       c watch case, k watch hand, o outline (generated).
struct Mascot: Identifiable {
    let id: String
    let name: String
    let base: [String]
    let eyeRows: [Int]
    let eyeX: [Int]               // left column of each 2-wide eye
    let mouth: (row: Int, x: Int)?
    let pawRow: Int
    let leftPaw: ClosedRange<Int>
    let rightPaw: ClosedRange<Int>
    var eyeW: Int = 2              // eye width in pixels
    var face: Character = "b"      // colour behind the eyes (for blinks)
    var watch: (x: Int, y: Int) = (9, 13)   // top-left of the held watch
    var pawFill: Character = "w"   // paws either side of the watch
    var arm: [(Int, Int)] = []     // left arm's spine when raised, shoulder -> paw; drawn 2px thick and mirrored
    var armClear: [(Int, Int)] = [] // pixels removed when the arms go up (resting flippers, a tail in the way)
    var turn: Int = 2              // pixels the face swings over when he turns to the laptop
}

enum Sprite {
    // Canvas is the 24x22 drawing plus a margin (2 left/right, 2 on top) so
    // raised arms have room.
    static let W = 28
    static let H = 24
    static let padX = 2
    static let padY = 2

    static let mascots: [Mascot] = [
        // ── chubby cat (the original) ──
        Mascot(id: "cat", name: "Chubby cat", base: [
            "........................",
            ".....b............b.....",
            "....bbb..........bbb....",
            "....biib........biib....",
            "...bbibbbbbbbbbbbbibb...",
            "..bbbbbbbbbbbbbbbbbbbb..",
            "..bbbbbbbbbbbbbbbbbbbb..",
            "..bbbbeebbbbbbbbeebbbb..",
            "..bbbbeebbbbbbbbeebbbb..",
            "..bbppbbbwwnnwwbbbppbb..",
            "..bbbbbbbwwwwwwbbbbbbb..",
            "...bbbbbbbbbbbbbbbbbb...",
            "......dddddddddddd....b.",
            ".....bbbbbwwwwbbbbb...b.",
            "....bbbbbbwwwwbbbbdd..b.",
            "....bbbbbbwwwwbbbbdd.b..",
            "....bbbbbbwwwwbbbbdd.b..",
            "....bbbbbbwwwwbbbbddb...",
            "....bwwwwbbbbbbwwwwd....",
            ".....wwwwbbbbbbwwww.....",
            "........................",
            "........................",
        ], eyeRows: [7, 8], eyeX: [6, 16], mouth: (10, 11),
           pawRow: 19, leftPaw: 5...8, rightPaw: 15...18,
           arm: [(4, 14), (3, 13), (2, 12), (1, 11), (0, 10), (0, 9)], armClear: [(22, 12), (22, 13), (22, 14), (21, 15), (21, 16), (20, 17)]),

        // ── slim cat: small head, long body, tall curly tail ──
        Mascot(id: "slimcat", name: "Slim cat", base: [
            "........................",
            ".......b........b.......",
            ".......bb......bb.......",
            ".......bib....bib.......",
            "......bbbbbbbbbbbb......",
            "......bbbbbbbbbbbb......",
            "......bbbbbbbbbbbb......",
            "......bbebbbbbbebb......",
            "......bbebbbbbbebb......",
            "......bpbbwnnwbbpb...b..",
            ".......bbbwwwwbbb...b...",
            "........dddddddd....b...",
            ".........bbwwbb.....b...",
            "........bbbwwbbb....b...",
            "........bbbwwbbd...b....",
            ".......bbbbbbbbbd..b....",
            ".......bbbbbbbbbd.b.....",
            ".......bbbbbbbbbdb......",
            ".......bwwbbbbwwd.......",
            "........ww....ww........",
            "........................",
            "........................",
        ], eyeRows: [7, 8], eyeX: [8, 15], mouth: (10, 11),
           pawRow: 19, leftPaw: 8...9, rightPaw: 14...15,
           eyeW: 1, watch: (9, 12),
           arm: [(7, 14), (6, 13), (5, 12), (4, 11), (3, 10), (3, 9)], armClear: [(21, 9), (20, 10), (20, 11), (20, 12), (20, 13), (19, 14), (19, 15), (18, 16), (17, 17)]),

        // ── bunny: tall ears, slim body, big feet, cotton tail ──
        Mascot(id: "bunny", name: "Bunny", base: [
            "........................",
            ".......b........b.......",
            "......bib......bib......",
            "......bib......bib......",
            "......bib......bib......",
            "......bibbbbbbbbib......",
            "......bbbbbbbbbbbb......",
            "......bbbbbbbbbbbb......",
            "......bbebbbbbbebb......",
            "......bbebbbbbbebb......",
            "......bpbbwnnwbbpb......",
            ".......bbbwwwwbbb.......",
            "........dddddddd........",
            ".........bbwwbb.........",
            "........bbbwwbbb........",
            "........bbbwwbbd........",
            ".......bbbbbbbbbdww.....",
            ".......bbbbbbbbbdww.....",
            ".......bwwbbbbwwd.......",
            "......wwww....wwww......",
            "........................",
            "........................",
        ], eyeRows: [8, 9], eyeX: [8, 15], mouth: (11, 11),
           pawRow: 19, leftPaw: 6...9, rightPaw: 14...17,
           eyeW: 1,
           arm: [(7, 15), (6, 14), (5, 13), (4, 12), (3, 11), (3, 10)]),

        // ── fox: big ears, cheek tufts, pointed chin, bushy tail ──
        Mascot(id: "fox", name: "Fox", base: [
            "........................",
            ".....b............b.....",
            ".....bb..........bb.....",
            ".....bib........bib.....",
            ".....biibbbbbbbbiib.....",
            "....bbbbbbbbbbbbbbbb....",
            "....bbbbbbbbbbbbbbbb....",
            "....bbbbebbbbbbebbbb....",
            "...wwbbbebbbbbbebbbww...",
            "....wpwwbbbbbbbbwwpw....",
            ".....wwwwwwnnwwwwww.....",
            ".......wwwwwwwwww.......",
            ".........wwwwww....ww...",
            "........bbbwwbbb..wwww..",
            "........bbbwwbbd..bbbb..",
            ".......bbbbwwbbbdbbbbb..",
            ".......bbbbbbbbbdbbbb...",
            ".......bbbbbbbbbdbbb....",
            ".......bddbbbbdddbb.....",
            "........dd....dd........",
            "........................",
            "........................",
        ], eyeRows: [7, 8], eyeX: [8, 15], mouth: (11, 11),
           pawRow: 19, leftPaw: 8...9, rightPaw: 14...15,
           eyeW: 1,
           arm: [(7, 14), (6, 13), (5, 12), (4, 11), (3, 10), (3, 9)]),

        // ── puppy: floppy ears, wagging tail ──
        Mascot(id: "dog", name: "Puppy", base: [
            "........................",
            "........................",
            "........................",
            ".......bbbbbbbbbb.......",
            "......bbbbbbbbbbbb......",
            "....ddbbbbbbbbbbbbdd....",
            "...dddbbbbbbbbbbbbddd...",
            "...dddbbebbbbbbebbddd...",
            "...dddbbebbbbbbebbddd...",
            "...dddbpbwwnnwwbpbddd...",
            "....dd.bbwwwwwwbb.dd....",
            "........dddddddd........",
            "........bbbwwbbb...b....",
            ".......bbbbwwbbbb..b....",
            ".......bbbbwwbbbd.b.....",
            ".......bbbbbbbbbdb......",
            ".......bbbbbbbbbd.......",
            ".......bbbbbbbbbd.......",
            ".......bwwbbbbwwd.......",
            "........ww....ww........",
            "........................",
            "........................",
        ], eyeRows: [7, 8], eyeX: [8, 15], mouth: (10, 11),
           pawRow: 19, leftPaw: 8...9, rightPaw: 14...15,
           eyeW: 1, watch: (9, 12),
           arm: [(6, 14), (5, 13), (4, 12), (3, 11), (2, 10), (2, 9)], armClear: [(19, 12), (19, 13), (18, 14), (17, 15)]),

        // ── mouse: huge round ears, tiny body, pink tail ──
        Mascot(id: "mouse", name: "Mouse", base: [
            "........................",
            "........................",
            "........................",
            "...bbbb..........bbbb...",
            "..bbiibb........bbiibb..",
            "..biiiib........biiiib..",
            "..biiiibbbbbbbbbbiiiib..",
            "...bbbbbbbbbbbbbbbbbb...",
            "......bbbbbbbbbbbb......",
            "......bbebbbbbbebb......",
            "......bbebbbbbbebb......",
            "......bpbbbnnbbbpb......",
            ".......bbbwwwwbbb.......",
            "........dddddddd........",
            ".........bwwwwb.....i...",
            "........bbwwwwbb.....i..",
            "........bbwwwwbd.....i..",
            "........bbbbbbbd....i...",
            ".......bwwbbbbwwdiii....",
            "........ww....ww........",
            "........................",
            "........................",
        ], eyeRows: [9, 10], eyeX: [8, 15], mouth: (12, 11),
           pawRow: 19, leftPaw: 8...9, rightPaw: 14...15,
           eyeW: 1, watch: (9, 14),
           arm: [(7, 16), (6, 15), (5, 14), (4, 13), (3, 12), (3, 11)], armClear: [(20, 14), (21, 15), (21, 16), (20, 17), (17, 18), (18, 18), (19, 18)]),

        // ── bear: the big round one ──
        Mascot(id: "bear", name: "Bear", base: [
            "........................",
            "........................",
            "....bbb..........bbb....",
            "...bbibb........bbibb...",
            "...bbbbbbbbbbbbbbbbbb...",
            "..bbbbbbbbbbbbbbbbbbbb..",
            "..bbbbbbbbbbbbbbbbbbbb..",
            "..bbbbeebbbbbbbbeebbbb..",
            "..bbbbeebbbbbbbbeebbbb..",
            "..bbppbbwwwnnwwwbbppbb..",
            "..bbbbbbwwwwwwwwbbbbbb..",
            "...bbbbbbwwwwwwbbbbbb...",
            "......dddddddddddd......",
            ".....bbbbbwwwwbbbbb.....",
            "....bbbbbbwwwwbbbbdd....",
            "....bbbbbbwwwwbbbbdd....",
            "....bbbbbbwwwwbbbbdd....",
            "....bbbbbbwwwwbbbbdd....",
            "....bwwwwbbbbbbwwwwd....",
            ".....wwwwbbbbbbwwww.....",
            "........................",
            "........................",
        ], eyeRows: [7, 8], eyeX: [6, 16], mouth: (10, 11),
           pawRow: 19, leftPaw: 5...8, rightPaw: 15...18,
           arm: [(4, 14), (3, 13), (2, 12), (1, 11), (0, 10), (0, 9)]),

        // ── owl: ear tufts, eye discs, folded wings ──
        Mascot(id: "owl", name: "Owl", base: [
            "........................",
            "........................",
            "........................",
            "......b..........b......",
            "......bb........bb......",
            "......bbbbbbbbbbbb......",
            ".....bbbbbbbbbbbbbb.....",
            ".....bwwwwbbbbwwwwb.....",
            ".....bweewbbbbweewb.....",
            ".....bweewbaabweewb.....",
            ".....bwwwwbbbbwwwwb.....",
            ".....bbbbbbbbbbbbbb.....",
            ".....ddbbwwwwwwbbdd.....",
            ".....ddbwwwwwwwwbdd.....",
            ".....ddbwwwwwwwwbdd.....",
            ".....ddbwwwwwwwwbdd.....",
            ".....ddbbwwwwwwbbdd.....",
            "......dbbbbbbbbbbd......",
            ".......bbbbbbbbbb.......",
            "........aa....aa........",
            "........................",
            "........................",
        ], eyeRows: [8, 9], eyeX: [7, 15], mouth: nil,
           pawRow: 19, leftPaw: 8...9, rightPaw: 14...15,
           face: "w", watch: (9, 13), pawFill: "b",
           arm: [(4, 13), (3, 12), (2, 11), (1, 10), (1, 9)]),

        // ── penguin: tall oval, white face mask, flippers out ──
        Mascot(id: "penguin", name: "Penguin", base: [
            "........................",
            "........................",
            "..........bbbb..........",
            "........bbbbbbbb........",
            ".......bbbbbbbbbb.......",
            "......bbbwwbbwwbbb......",
            "......bbwwwwwwwwbb......",
            "......bbwewwwwewbb......",
            ".....bbbwewwwwewbbb.....",
            ".....bbpwwwaawwwpbb.....",
            ".....bbwwwwwwwwwwbb.....",
            "....bbbwwwwwwwwwwbbb....",
            "...bbbbwwwwwwwwwwbbbb...",
            "..bb.bbwwwwwwwwwwbb.bb..",
            "..b..bbwwwwwwwwwwbb..b..",
            ".....bbwwwwwwwwwwbb.....",
            ".....bbwwwwwwwwwwbb.....",
            "......bbwwwwwwwwbb......",
            ".......dddddddddd.......",
            "......aaaa....aaaa......",
            "........................",
            "........................",
        ], eyeRows: [7, 8], eyeX: [9, 14], mouth: nil,
           pawRow: 19, leftPaw: 6...9, rightPaw: 14...17,
           eyeW: 1, face: "w", pawFill: "b",
           arm: [(4, 12), (3, 11), (2, 10), (1, 9), (1, 8)], armClear: [(4, 11), (3, 12), (4, 12), (2, 13), (3, 13), (2, 14), (19, 11), (19, 12), (20, 12), (20, 13), (21, 13), (21, 14)]),

        // ── chick ──
        Mascot(id: "chick", name: "Chick", base: [
            "............b...........",
            "...........bb...........",
            "........bbbbbbbb........",
            "......bbbbbbbbbbbb......",
            ".....bbbbbbbbbbbbbb.....",
            "....bbbbbbbbbbbbbbbb....",
            "...bbbbbbbbbbbbbbbbbb...",
            "...bbbeebbbbbbbbeebbb...",
            "...bbbeebbbbbbbbeebbb...",
            "...bppbbbbaaaabbbbppb...",
            "..bbbbbbbbbaabbbbbbbbb..",
            "..bbbbbbbbbbbbbbbbbbbb..",
            ".dbbbbbbbwwwwwwbbbbbbbd.",
            ".ddbbbbbbwwwwwwbbbbbbdd.",
            "..ddbbbbbwwwwwwbbbbbdd..",
            "..bbbbbbbwwwwwwbbbbbbb..",
            "...bbbbbbbwwwwbbbbbbb...",
            "....bbbbbbbbbbbbbbbb....",
            ".......aa......aa.......",
            "......aaa......aaa......",
            "........................",
            "........................",
        ], eyeRows: [7, 8], eyeX: [6, 16], mouth: nil,
           pawRow: 19, leftPaw: 6...8, rightPaw: 15...17,
           arm: [(1, 13), (0, 12), (-1, 11), (-1, 10)]),

        // ── frog: wide and flat ──
        Mascot(id: "frog", name: "Frog", base: [
            "........................",
            "........................",
            ".....bbbb......bbbb.....",
            "....bbbbbb....bbbbbb....",
            "....bbeebb....bbeebb....",
            "..bbbbeebbbbbbbbeebbbb..",
            "..bbbbbbbbbbbbbbbbbbbb..",
            "..bbppbbbbbbbbbbbbppbb..",
            "..bbbbbebbbbbbbbebbbbb..",
            "..bbbbbbeeeeeeeebbbbbb..",
            "...bbbbbbbbbbbbbbbbbb...",
            ".....dddddddddddddd.....",
            "....bbbbwwwwwwwwbbbb....",
            "...bbbbwwwwwwwwwwbbbb...",
            "...bbbbwwwwwwwwwwbbdd...",
            "...bbbbwwwwwwwwwwbbdd...",
            "....bbbwwwwwwwwwwbdd....",
            "..bbbbbbwwwwwwwwbbbbbb..",
            ".bbbbb............bbbbb.",
            "........................",
            "........................",
            "........................",
        ], eyeRows: [4, 5], eyeX: [6, 16], mouth: nil,
           pawRow: 18, leftPaw: 1...5, rightPaw: 18...22,
           arm: [(3, 14), (2, 13), (1, 12), (0, 11), (0, 10)], turn: 1),

        // ── ghost: no legs, wavy hem, little arms ──
        Mascot(id: "ghost", name: "Ghost", base: [
            "........................",
            "........................",
            "..........bbbb..........",
            "........bbbbbbbb........",
            ".......bbbbbbbbbb.......",
            "......bbbbbbbbbbbb......",
            "......bbbbbbbbbbbb......",
            "......bbeebbbbeebb......",
            "......bbeebbbbeebb......",
            "......bpbbbbbbbbpb......",
            "......bbbbbbbbbbbb......",
            "....bbbbbbbbbbbbbbbb....",
            ".....bbbbbbbbbbbbbb.....",
            "......bbbbbbbbbbbd......",
            "......bbbbbbbbbbbd......",
            "......bbbbbbbbbbbd......",
            ".....bbbbbbbbbbbbbd.....",
            ".....bbbbbbbbbbbbbd.....",
            ".....bb.bb.bb.bb.bb.....",
            "........................",
            "........................",
            "........................",
        ], eyeRows: [7, 8], eyeX: [8, 14], mouth: (10, 11),
           pawRow: 18, leftPaw: 8...9, rightPaw: 14...15,
           watch: (9, 12), pawFill: "b",
           arm: [(5, 13), (4, 12), (3, 11), (2, 10), (2, 9)], armClear: [(4, 11), (5, 11), (19, 11), (18, 11), (5, 12), (18, 12)]),
    ]

    static func mascot(_ id: String) -> Mascot { mascots.first { $0.id == id } ?? mascots[0] }

    static func build(_ m: Mascot, _ pose: Pose) -> [[Character]] {
        var g = [[Character]](repeating: [Character](repeating: ".", count: W), count: H)
        for (y, row) in m.base.enumerated() {
            for (x, ch) in row.enumerated() { g[y + padY][x + padX] = ch }
        }
        // all coordinates below are in the 24x22 drawing's space
        func set(_ x: Int, _ y: Int, _ c: Character) {
            let gx = x + padX, gy = y + padY
            guard gy >= 0, gy < H, gx >= 0, gx < W else { return }
            g[gy][gx] = c
        }
        func get(_ x: Int, _ y: Int) -> Character {
            let gx = x + padX, gy = y + padY
            guard gy >= 0, gy < H, gx >= 0, gx < W else { return "#" }
            return g[gy][gx]
        }
        func happyFace() {
            if let last = m.eyeRows.last {
                for ex in m.eyeX {
                    for k in 0..<m.eyeW { set(ex + k, last, m.face) }
                    set(ex - 1, last, "e"); set(ex + m.eyeW, last, "e")
                }
            }
            if let mo = m.mouth { set(mo.x, mo.row, "e"); set(mo.x + 1, mo.row, "e") }
        }

        // sitting: squash the lower body by a row so he drops down, and fill
        // the gap between the feet so he rests on his bottom
        func sitDown() {
            let cut = m.pawRow - 2 + padY
            for gy in stride(from: cut, to: 0, by: -1) { g[gy] = g[gy - 1] }
            g[0] = [Character](repeating: ".", count: W)
            let lo = m.leftPaw.upperBound + 1, hi = m.rightPaw.lowerBound - 1
            if lo <= hi {
                for x in lo...hi where get(x, m.pawRow) == "." && get(x, m.pawRow - 1) != "." {
                    set(x, m.pawRow, get(x, m.pawRow - 1) == "w" ? "w" : "b")
                }
            }
        }

        // three-quarter turn toward our right (where the laptop sits): in
        // each wide run of pixels, repeat the one just inside the left edge and
        // drop a plain fur pixel just inside the right edge. Edges stay put
        // while the face, belly and feet swing over and the far side
        // foreshortens. Narrow runs (ear tips, tails, flippers) are left alone.
        func turnRight(_ steps: Int) {
            let plain: Set<Character> = ["b", "d", "w"]
            for gy in 0..<H {
                var row = g[gy]
                var runs: [(Int, Int)] = []
                var x = 0
                while x < W {
                    if row[x] == "." { x += 1; continue }
                    let a = x
                    while x < W && row[x] != "." { x += 1 }
                    runs.append((a, x - 1))
                }
                for (a, b) in runs where b - a >= 5 {
                    for _ in 0..<steps {
                        guard let cut = stride(from: b - 1, to: a + 1, by: -1).first(where: { plain.contains(row[$0]) })
                        else { break }
                        row.remove(at: cut)
                        row.insert(row[a + 1], at: a + 1)
                    }
                }
                g[gy] = row
            }
        }

        switch pose {
        case .blink, .sleep:
            // close the eyes down to their bottom row
            for r in m.eyeRows.dropLast() { for ex in m.eyeX { for k in 0..<m.eyeW { set(ex + k, r, m.face) } } }
        case .cheer:
            happyFace()
        case .armsUp:
            happyFace()
            for (x, y) in m.armClear { set(x, y, ".") }
        case .clock:
            // pocket watch held against the chest, paws either side
            let (wx, wy) = m.watch
            set(wx + 2, wy, "c"); set(wx + 3, wy, "c")
            set(wx + 1, wy + 1, "c"); set(wx + 2, wy + 1, "C"); set(wx + 3, wy + 1, "C"); set(wx + 4, wy + 1, "c")
            set(wx, wy + 2, m.pawFill); set(wx + 1, wy + 2, "c"); set(wx + 2, wy + 2, "C"); set(wx + 3, wy + 2, "k")
            set(wx + 4, wy + 2, "c"); set(wx + 5, wy + 2, m.pawFill)
            set(wx + 2, wy + 3, "c"); set(wx + 3, wy + 3, "c")
        case .mug1, .mug2:
            // a mug of cocoa held in both paws
            let (wx, wy) = m.watch
            set(wx + 1, wy, "M"); set(wx + 2, wy, "q"); set(wx + 3, wy, "q"); set(wx + 4, wy, "M")
            set(wx, wy + 1, m.pawFill)
            for k in 1...4 { set(wx + k, wy + 1, "m"); set(wx + k, wy + 2, "m") }
            set(wx + 5, wy + 1, "M")
            set(wx, wy + 2, m.pawFill); set(wx + 5, wy + 2, m.pawFill)
            for k in 1...4 { set(wx + k, wy + 3, "M") }
        case .laptop1, .laptop2, .laptopBlink:
            if pose == .laptopBlink {
                for r in m.eyeRows.dropLast() { for ex in m.eyeX { for k in 0..<m.eyeW { set(ex + k, r, m.face) } } }
            }
            // the far eye is seen at an angle, so it's a pixel narrower
            if m.eyeW > 1, let far = m.eyeX.last {
                for r in m.eyeRows { set(far + m.eyeW - 1, r, m.face) }
            }
            sitDown()
            turnRight(m.turn)
        case .walk1:
            for x in m.leftPaw { set(x, m.pawRow, ".") }
        case .walk2:
            for x in m.rightPaw { set(x, m.pawRow, ".") }
        case .idle:
            break
        }

        outline(&g)

        // raised arms go on after the body outline and get their own outline,
        // so they read as limbs held up in front of the head and body
        if pose == .armsUp, let top = m.arm.last {
            var cells: [(Int, Int, Character)] = []
            for (x, y) in m.arm.dropLast() { cells += [(x, y, "B"), (x + 1, y, "B")] }
            cells += [(top.0, top.1, "W"), (top.0 + 1, top.1, "W"), (top.0, top.1 - 1, "W"), (top.0 + 1, top.1 - 1, "W")]
            let paw: Character = m.pawFill == "w" ? "W" : "B"
            for (x, y, c) in cells {
                let col: Character = c == "W" ? paw : "B"
                set(x, y, col)
                set(23 - x, y, col)
            }
            outline(&g, only: ["B", "W"], over: true)
        }

        // steam curling up off the cocoa (no outline, it's vapour)
        if pose == .mug1 || pose == .mug2 {
            let (wx, wy) = m.watch
            let a = pose == .mug1 ? 2 : 3, b = pose == .mug1 ? 3 : 2
            if get(wx + a, wy - 1) != "e" { set(wx + a, wy - 1, "s") }
            if get(wx + b, wy - 2) != "e" { set(wx + b, wy - 2, "s") }
        }

        if pose == .laptop1 || pose == .laptop2 || pose == .laptopBlink {
            // open laptop on the floor in front of him, on his left (our right),
            // turned 45° so the screen faces him and we see the back of the lid
            let art = pose == .laptop2 ? laptopArt2 : laptopArt1
            let oy = m.pawRow + 1 - (art.count - 1)
            let ox = 16
            for (y, row) in art.enumerated() {
                for (x, ch) in row.enumerated() where ch != "." { set(ox + x, oy + y, ch) }
            }
            outline(&g, only: ["L", "S", "J", "K"], over: true)
        }
        return g
    }

    // Seen from behind at 45°: L back of the lid (J logo), K lid/deck edges,
    // J keyboard deck poking out on his side, S screen light spilling onto it
    private static let laptopArt1 = [
        ".......LL",
        ".....LLLL",
        "...KLLLLL",
        "...KLLJLL",
        "..JKLLLLL",
        "JJSKLLLLL",
        "JSJKLLLKK",
        "KJJKLKK..",
        ".KKKK....",
    ]
    private static let laptopArt2 = [
        ".......LL",
        ".....LLLL",
        "...KLLLLL",
        "...KLLJLL",
        "..SKLLLLL",
        "JSJKLLLLL",
        "JJSKLLLKK",
        "KJJKLKK..",
        ".KKKK....",
    ]

    /// Adds an outline around filled pixels (or only around `only` colours).
    private static func outline(_ g: inout [[Character]], only: Set<Character>? = nil, over: Bool = false) {
        var add: [(Int, Int)] = []
        for y in 0..<H {
            for x in 0..<W where g[y][x] == "." || (over && !(only ?? []).contains(g[y][x]) && g[y][x] != "o") {
                for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    let nx = x + dx, ny = y + dy
                    guard nx >= 0, ny >= 0, nx < W, ny < H else { continue }
                    let v = g[ny][nx]
                    let hit = only.map { $0.contains(v) } ?? (v != "." && v != "o")
                    if hit { add.append((x, y)); break }
                }
            }
        }
        for (x, y) in add { g[y][x] = "o" }
    }

    private static let cache: [String: [[Character]]] = {
        var out: [String: [[Character]]] = [:]
        for m in mascots {
            for p in Pose.allCases {
                out["\(m.id).\(p.rawValue)"] = build(m, p)
            }
        }
        return out
    }()

    static func grid(_ mascot: String, _ pose: Pose) -> [[Character]] {
        cache["\(mascot).\(pose.rawValue)"] ?? cache["cat.\(pose.rawValue)"]!
    }
}

/// Draws one pose with square pixels.
struct SpriteView: View {
    var mascot: String
    var pose: Pose
    var palette: [Character: Color]
    var scale: CGFloat
    var flip: Bool = false

    var body: some View {
        Canvas { ctx, _ in
            let g = Sprite.grid(mascot, pose)
            for y in 0..<Sprite.H {
                for x in 0..<Sprite.W {
                    let ch = g[y][x]
                    guard ch != ".", let col = palette[ch] else { continue }
                    let dx = flip ? Sprite.W - 1 - x : x
                    let r = CGRect(x: CGFloat(dx) * scale, y: CGFloat(y) * scale, width: scale, height: scale)
                    ctx.fill(Path(r), with: .color(col))
                }
            }
        }
        .frame(width: CGFloat(Sprite.W) * scale, height: CGFloat(Sprite.H) * scale)
        .allowsHitTesting(false)
    }
}

/// Pixel timer dial for the hover bubble: gold rim, crown, tick marks, a hand,
/// and a coloured wedge for the time left that shrinks clockwise as it runs.
struct DialView: View {
    var fraction: Double        // time remaining, 1 = full, 0 = done
    var fill: Color             // phase colour
    var palette: [Character: Color]
    var size: CGFloat

    var body: some View {
        Canvas { ctx, sz in
            let n = 15, rows = 18
            let s = max(1, floor(min(sz.width / CGFloat(n), sz.height / CGFloat(rows))))
            let ox = floor((sz.width - CGFloat(n) * s) / 2)
            let oy = floor((sz.height - CGFloat(rows) * s) / 2)
            let outline = palette["o"] ?? .black
            let rim = palette["c"] ?? .yellow
            let face = palette["C"] ?? .white
            let ink = palette["e"] ?? .black
            func px(_ x: Int, _ y: Int, _ c: Color) {
                ctx.fill(Path(CGRect(x: ox + CGFloat(x) * s, y: oy + CGFloat(y) * s, width: s, height: s)), with: .color(c))
            }

            // crown + bow on top
            for x in 6...8 { px(x, 0, outline) }
            px(5, 1, outline); px(6, 1, rim); px(7, 1, rim); px(8, 1, rim); px(9, 1, outline)
            px(7, 2, outline)

            let f = max(0, min(1, fraction))
            let top = 3
            for y in 0..<n {
                for x in 0..<n {
                    let dx = Double(x) - 7, dy = Double(y) - 7
                    let d = (dx * dx + dy * dy).squareRoot()
                    if d <= 5.3 {
                        var ang = atan2(dx, -dy)             // 0 at 12 o'clock, clockwise
                        if ang < 0 { ang += 2 * .pi }
                        px(x, y + top, ang / (2 * .pi) < f ? fill : face)
                    } else if d <= 6.3 {
                        px(x, y + top, rim)
                    } else if d <= 7.3 {
                        px(x, y + top, outline)
                    }
                }
            }
            // tick marks at 12 / 3 / 6 / 9
            px(7, 2 + top, ink); px(12, 7 + top, ink); px(7, 12 + top, ink); px(2, 7 + top, ink)
            // hand pointing at the edge of the wedge, drawn as a connected
            // Bresenham line so it never breaks into loose pixels
            let ang = f * 2 * .pi
            let ex = Int((7 + sin(ang) * 4.6).rounded())
            let ey = Int((7 - cos(ang) * 4.6).rounded())
            var hx = 7, hy = 7
            let ddx = abs(ex - hx), ddy = -abs(ey - hy)
            let sx = hx < ex ? 1 : -1, sy = hy < ey ? 1 : -1
            var err = ddx + ddy
            while true {
                px(hx, hy + top, ink)
                if hx == ex && hy == ey { break }
                let e2 = 2 * err
                if e2 >= ddy { err += ddy; hx += sx }
                if e2 <= ddx { err += ddx; hy += sy }
            }
        }
        .frame(width: size, height: size * 18 / 15)
        .allowsHitTesting(false)
    }
}
