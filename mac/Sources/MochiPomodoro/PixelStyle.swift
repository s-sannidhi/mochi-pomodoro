import SwiftUI

let mono = Font.system(size: 11, weight: .regular, design: .monospaced)
func monoFont(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    .system(size: size, weight: weight, design: .monospaced)
}

/// Flat panel with a 2px border and a hard drop "shadow" in the border colour.
struct PixelBox: ViewModifier {
    var fill: Color
    var border: Color
    var drop: CGFloat = 4
    func body(content: Content) -> some View {
        content
            .background(fill)
            .overlay(Rectangle().strokeBorder(border, lineWidth: 2))
            .background(Rectangle().fill(border).offset(y: drop))
    }
}

extension View {
    func pixelBox(_ fill: Color, _ border: Color, drop: CGFloat = 4) -> some View {
        modifier(PixelBox(fill: fill, border: border, drop: drop))
    }
}

/// Chunky button that sinks into its shadow when pressed.
struct PixelButtonStyle: ButtonStyle {
    var fill: Color
    var ink: Color
    var border: Color
    var bold = false
    var padH: CGFloat = 16
    var padV: CGFloat = 11

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(monoFont(11, bold ? .bold : .regular))
            .tracking(1.6)
            .textCase(.uppercase)
            .foregroundStyle(ink)
            .padding(.horizontal, padH)
            .padding(.vertical, padV)
            .background(fill.brightness(pressed ? -0.05 : 0))
            .overlay(Rectangle().strokeBorder(border, lineWidth: 2))
            .offset(y: pressed ? 3 : 0)
            .background(Rectangle().fill(border).offset(y: 3))
            .contentShape(Rectangle())
    }
}

/// Chunky segmented progress bar: filled cells on a dark track.
struct PixelBar: View {
    var fraction: Double
    var fill: Color
    var theme: Theme
    var cells: Int = 12
    var height: CGFloat = 8

    var body: some View {
        let f = max(0, min(1, fraction))
        let done = f >= 1 ? cells : Int((f * Double(cells)).rounded(.down))
        HStack(spacing: 1.5) {
            ForEach(0..<cells, id: \.self) { i in
                Rectangle().fill(i < done ? fill : theme.dotC)
            }
        }
        .frame(height: height)
        .padding(2)
        .background(theme.bg2C)
        .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 1.5))
        .accessibilityElement()
        .accessibilityLabel("\(Int(f * 100)) percent")
    }
}

/// Square on/off switch.
struct PixelToggle: View {
    @Binding var isOn: Bool
    var theme: Theme
    var accent: Color

    var body: some View {
        Button { isOn.toggle() } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Rectangle().fill(isOn ? accent : theme.bg2C)
                Rectangle()
                    .fill(isOn ? theme.borderC : theme.panel2C)
                    .frame(width: 16, height: 16)
                    .padding(2)
            }
            .frame(width: 42, height: 22)
            .overlay(Rectangle().strokeBorder(theme.borderC, lineWidth: 2))
            .animation(.easeOut(duration: 0.1), value: isOn)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? "on" : "off")
    }
}
