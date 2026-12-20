import Foundation
import Combine

enum Phase: String {
    case focus, short, long
    var title: String {
        switch self {
        case .focus: return "Focus"
        case .short: return "Short Break"
        case .long: return "Long Break"
        }
    }
}

/// The clock. Tracks an absolute end time, so sleep/wake and app switches
/// never make it drift.
final class PomodoroEngine: ObservableObject {
    @Published private(set) var phase: Phase = .focus
    @Published private(set) var isRunning = false
    @Published private(set) var remaining: TimeInterval = 25 * 60
    @Published private(set) var completedInSet = 0
    /// Set for a few seconds when one block hands over to the next, so the
    /// mascot can throw his arms up and hold a "BREAK TIME!" / "WORK TIME!" sign.
    @Published private(set) var announceUntil: Date = .distantPast
    @Published private(set) var announcePhase: Phase = .focus
    static let announceLength: TimeInterval = 3.2

    /// Fired when the user (or auto-start) starts a block.
    var onStarted: ((Phase) -> Void)?
    /// Fired when a block runs out. `nextAutoStarts` tells you whether the next block kicked off by itself.
    var onFinished: ((Phase, Bool) -> Void)?

    private let settings: AppSettings
    private var endAt: Date?
    private var timer: Timer?
    private var lastTickSecond = -1
    private var bag = Set<AnyCancellable>()

    init(settings: AppSettings) {
        self.settings = settings
        remaining = length(.focus)

        // If the current block's length changes while idle, reflect it.
        Publishers.MergeMany(settings.$focusMin, settings.$shortMin, settings.$longMin)
            .dropFirst(3)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self, !self.isRunning else { return }
                self.remaining = self.length(self.phase)
            }
            .store(in: &bag)
    }

    func length(_ p: Phase) -> TimeInterval {
        switch p {
        case .focus: return TimeInterval(settings.focusMin * 60)
        case .short: return TimeInterval(settings.shortMin * 60)
        case .long: return TimeInterval(settings.longMin * 60)
        }
    }

    var total: TimeInterval { length(phase) }
    var fraction: Double { total > 0 ? max(0, min(1, remaining / total)) : 0 }
    var isCheering: Bool { announceUntil > Date() }
    /// How far into the announcement we are, in seconds.
    var announceAge: TimeInterval { Self.announceLength - announceUntil.timeIntervalSinceNow }
    var isOnBreak: Bool { isRunning && phase != .focus }
    var isFocusing: Bool { isRunning && phase == .focus }
    var hasProgress: Bool { remaining < total }

    static func format(_ t: TimeInterval) -> String {
        let s = max(0, Int(ceil(t)))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    // MARK: controls

    func toggle() { isRunning ? pause() : start() }

    func start() {
        if remaining <= 0 { advance(force: true); return }
        isRunning = true
        endAt = Date().addingTimeInterval(remaining)
        schedule()
        onStarted?(phase)
    }

    func pause() {
        guard isRunning else { return }
        if let endAt { remaining = max(0, endAt.timeIntervalSinceNow) }
        isRunning = false
        timer?.invalidate()
    }

    func reset() {
        isRunning = false
        timer?.invalidate()
        remaining = length(phase)
    }

    func setPhase(_ p: Phase) {
        isRunning = false
        timer?.invalidate()
        phase = p
        remaining = length(p)
    }

    func skip() {
        timer?.invalidate()
        isRunning = false
        if phase == .focus { completedInSet += 1 }
        advance(force: false)
        announce()
    }

    private func announce() {
        announcePhase = phase
        announceUntil = Date().addingTimeInterval(Self.announceLength)
    }

    // MARK: internals

    private func schedule() {
        timer?.invalidate()
        let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isRunning, let endAt else { return }
        remaining = max(0, endAt.timeIntervalSinceNow)
        let sec = Int(ceil(remaining))
        if settings.tick && settings.sound && sec != lastTickSecond && remaining > 0 {
            lastTickSecond = sec
            Chip.shared.tick(volume: settings.volume)
        }
        if remaining <= 0 { complete() }
    }

    private func complete() {
        timer?.invalidate()
        isRunning = false
        remaining = 0

        let finished = phase
        if finished == .focus {
            settings.recordFocus(minutes: settings.focusMin)
            completedInSet += 1
        }
        if settings.sound { Chip.shared.play(settings.alarm, volume: settings.volume) }
        let autoNext = advance(force: false)
        announce()
        onFinished?(finished, autoNext)
    }

    /// Moves to the next block. Returns true if it started automatically.
    @discardableResult
    private func advance(force: Bool) -> Bool {
        let next: Phase
        if phase == .focus {
            if completedInSet >= settings.roundsPerSet {
                next = .long
                completedInSet = 0
            } else {
                next = .short
            }
        } else {
            next = .focus
        }
        phase = next
        remaining = length(next)
        isRunning = false
        let auto = next == .focus ? settings.autoFocus : settings.autoBreak
        if auto || force { start(); return true }
        return false
    }
}
