import AppKit

// build.sh calls the binary once with this flag to draw the app icon.
if let i = CommandLine.arguments.firstIndex(of: "--render-icon-layers"), i + 1 < CommandLine.arguments.count {
    MainActor.assumeIsolated { LayeredIcon.render(to: CommandLine.arguments[i + 1]) }
    exit(0)
}
if let i = CommandLine.arguments.firstIndex(of: "--render-icon"), i + 1 < CommandLine.arguments.count {
    let dir = CommandLine.arguments[i + 1]
    MainActor.assumeIsolated { IconRenderer.render(to: dir) }
    exit(0)
}
if let i = CommandLine.arguments.firstIndex(of: "--render-preview"), i + 1 < CommandLine.arguments.count {
    let dir = CommandLine.arguments[i + 1]
    MainActor.assumeIsolated { PreviewRenderer.render(to: dir) }
    exit(0)
}

// dev aid: print a pose's pixel grid, e.g. --dump-grid cat laptop1
if let i = CommandLine.arguments.firstIndex(of: "--dump-grid"), i + 2 < CommandLine.arguments.count,
   let pose = Pose(rawValue: CommandLine.arguments[i + 2]) {
    for row in Sprite.grid(CommandLine.arguments[i + 1], pose) { print(String(row)) }
    exit(0)
}

let delegate = AppDelegate()
let app = NSApplication.shared
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
