import AVFoundation

/// Tiny chiptune synth: notes are rendered into a PCM buffer at play time.
/// No audio files ship with the app.
final class Chip {
    static let shared = Chip()

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let rate: Double = 44_100
    private let format: AVAudioFormat
    private var started = false

    enum Wave { case square, triangle, sine }
    struct Note { let f: Double; let t: Double; let d: Double; let w: Wave; let g: Double }

    private init() {
        format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
    }

    private func ensureRunning() -> Bool {
        if !started {
            do { try engine.start(); started = true } catch { return false }
        }
        if !player.isPlaying { player.play() }
        return true
    }

    private func render(_ notes: [Note], volume: Double) -> AVAudioPCMBuffer? {
        let total = (notes.map { $0.t + $0.d }.max() ?? 0.1) + 0.05
        let frames = AVAudioFrameCount(total * rate)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let data = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = frames
        for i in 0..<Int(frames) { data[i] = 0 }
        for n in notes {
            let start = Int(n.t * rate), len = Int(n.d * rate)
            for i in 0..<len {
                let idx = start + i
                if idx >= Int(frames) { break }
                let time = Double(i) / rate
                let ph = (time * n.f).truncatingRemainder(dividingBy: 1)
                let v: Double
                switch n.w {
                case .square: v = ph < 0.5 ? 1 : -1
                case .triangle: v = 4 * abs(ph - 0.5) - 1
                case .sine: v = sin(2 * .pi * ph)
                }
                let env = min(1, time / 0.012) * exp(-time * 5.5 / n.d)
                data[idx] += Float(v * env * n.g * volume)
            }
        }
        return buf
    }

    private func schedule(_ notes: [Note], volume: Double) {
        guard volume > 0, ensureRunning(), let buf = render(notes, volume: volume) else { return }
        player.scheduleBuffer(buf, completionHandler: nil)
    }

    func play(_ style: String, volume: Double) {
        let notes: [Note]
        switch style {
        case "arp":
            notes = [523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5, 1318.5].enumerated().map {
                Note(f: $0.element, t: Double($0.offset) * 0.085, d: 0.16, w: .square, g: 0.14)
            }
        case "bell":
            notes = [Note(f: 880, t: 0, d: 1.1, w: .sine, g: 0.32),
                     Note(f: 1760, t: 0, d: 0.8, w: .sine, g: 0.1),
                     Note(f: 2640, t: 0.02, d: 0.5, w: .sine, g: 0.05)]
        case "blip":
            notes = [Note(f: 1046.5, t: 0, d: 0.09, w: .square, g: 0.2),
                     Note(f: 1567.98, t: 0.1, d: 0.12, w: .square, g: 0.2)]
        default: // chime
            notes = [(659.25, 0.0), (830.61, 0.12), (987.77, 0.24), (1318.5, 0.38)].map {
                Note(f: $0.0, t: $0.1, d: 0.34, w: .triangle, g: 0.28)
            }
        }
        schedule(notes, volume: volume)
    }

    func tick(volume: Double) {
        schedule([Note(f: 1800, t: 0, d: 0.018, w: .square, g: 0.05)], volume: volume)
    }

    func pop(volume: Double) {
        schedule([Note(f: 740, t: 0, d: 0.05, w: .triangle, g: 0.16),
                  Note(f: 1100, t: 0.05, d: 0.06, w: .triangle, g: 0.14)], volume: volume)
    }
}
