import Foundation
import Combine

/// Every user-facing preference, persisted to UserDefaults on change.
final class AppSettings: ObservableObject {
    private let d = UserDefaults.standard

    static let defaults: [String: Any] = [
        "focusMin": 25, "shortMin": 5, "longMin": 15, "roundsPerSet": 4,
        "autoBreak": true, "autoFocus": false,
        "hideOnStart": true, "showOnFinish": true,
        "sound": true, "alarm": "chime", "volume": 0.55, "tick": false,
        "notify": true,
        "petOn": true, "petAlways": true, "petRoam": true, "petClock": true, "petSize": 4.0,
        "petPlace": "bottom", "petSide": "left", "petRange": "edge", "petDisplay": "main",
        "petHomeX": 0.03, "petFreeY": 0.5,
        "theme": "mocha", "catColor": "blue", "mascot": "cat",
        "task": "", "dailyGoal": 4,
        "captureKey": "opt-space", "petReact": true,
        "remindMorning": true, "morningAt": 540, "remindEvening": true, "eveningAt": 1200,
    ]

    @Published var focusMin: Int { didSet { d.set(focusMin, forKey: "focusMin") } }
    @Published var shortMin: Int { didSet { d.set(shortMin, forKey: "shortMin") } }
    @Published var longMin: Int { didSet { d.set(longMin, forKey: "longMin") } }
    @Published var roundsPerSet: Int { didSet { d.set(roundsPerSet, forKey: "roundsPerSet") } }
    @Published var autoBreak: Bool { didSet { d.set(autoBreak, forKey: "autoBreak") } }
    @Published var autoFocus: Bool { didSet { d.set(autoFocus, forKey: "autoFocus") } }

    /// Close the window when a session starts (click Mochi to bring it back).
    @Published var hideOnStart: Bool { didSet { d.set(hideOnStart, forKey: "hideOnStart") } }
    /// Bring the window back when a block ends and the next one waits for you.
    @Published var showOnFinish: Bool { didSet { d.set(showOnFinish, forKey: "showOnFinish") } }

    @Published var sound: Bool { didSet { d.set(sound, forKey: "sound") } }
    @Published var alarm: String { didSet { d.set(alarm, forKey: "alarm") } }
    @Published var volume: Double { didSet { d.set(volume, forKey: "volume") } }
    @Published var tick: Bool { didSet { d.set(tick, forKey: "tick") } }
    @Published var notify: Bool { didSet { d.set(notify, forKey: "notify") } }

    @Published var petOn: Bool { didSet { d.set(petOn, forKey: "petOn") } }
    @Published var petAlways: Bool { didSet { d.set(petAlways, forKey: "petAlways") } }
    @Published var petRoam: Bool { didSet { d.set(petRoam, forKey: "petRoam") } }
    @Published var petClock: Bool { didSet { d.set(petClock, forKey: "petClock") } }
    @Published var petSize: Double { didSet { d.set(petSize, forKey: "petSize") } }
    /// "bottom" (above the Dock), "top" (under the menu bar) or "free" (wherever you dropped him).
    @Published var petPlace: String { didSet { d.set(petPlace, forKey: "petPlace") } }
    /// Home spot on the edge: "left", "center", "right", or "custom" (set by dragging).
    @Published var petSide: String { didSet { d.set(petSide, forKey: "petSide") } }
    /// "edge" = wander the whole edge, "nearby" = stay close to his spot.
    @Published var petRange: String { didSet { d.set(petRange, forKey: "petRange") } }
    /// Display name, or "main".
    @Published var petDisplay: String { didSet { d.set(petDisplay, forKey: "petDisplay") } }
    @Published var petHomeX: Double { didSet { d.set(petHomeX, forKey: "petHomeX") } }
    @Published var petFreeY: Double { didSet { d.set(petFreeY, forKey: "petFreeY") } }

    @Published var theme: String { didSet { d.set(theme, forKey: "theme") } }
    @Published var catColor: String { didSet { d.set(catColor, forKey: "catColor") } }
    @Published var mascot: String { didSet { d.set(mascot, forKey: "mascot") } }
    @Published var task: String { didSet { d.set(task, forKey: "task") } }

    /// Focus blocks a day you're aiming for; hitting it keeps your streak going.
    @Published var dailyGoal: Int { didSet { d.set(dailyGoal, forKey: "dailyGoal") } }
    /// Global quick-capture shortcut (see HotKey.choices), or "off".
    @Published var captureKey: String { didSet { d.set(captureKey, forKey: "captureKey") } }
    /// Cheer when you finish things, worry when things are overdue.
    @Published var petReact: Bool { didSet { d.set(petReact, forKey: "petReact") } }
    /// Morning summary and an evening heads-up for tomorrow; times are minutes after midnight.
    @Published var remindMorning: Bool { didSet { d.set(remindMorning, forKey: "remindMorning") } }
    @Published var morningAt: Int { didSet { d.set(morningAt, forKey: "morningAt") } }
    @Published var remindEvening: Bool { didSet { d.set(remindEvening, forKey: "remindEvening") } }
    @Published var eveningAt: Int { didSet { d.set(eveningAt, forKey: "eveningAt") } }

    @Published var streak: Int { didSet { d.set(streak, forKey: "streak") } }
    @Published var lastGoalDate: String { didSet { d.set(lastGoalDate, forKey: "lastGoalDate") } }

    // stats
    @Published var statDate: String { didSet { d.set(statDate, forKey: "statDate") } }
    @Published var todayCount: Int { didSet { d.set(todayCount, forKey: "todayCount") } }
    @Published var todayMinutes: Int { didSet { d.set(todayMinutes, forKey: "todayMinutes") } }
    @Published var totalCount: Int { didSet { d.set(totalCount, forKey: "totalCount") } }

    var themeValue: Theme { Theme.named(theme) }

    init() {
        d.register(defaults: Self.defaults)
        focusMin = d.integer(forKey: "focusMin")
        shortMin = d.integer(forKey: "shortMin")
        longMin = d.integer(forKey: "longMin")
        roundsPerSet = d.integer(forKey: "roundsPerSet")
        autoBreak = d.bool(forKey: "autoBreak")
        autoFocus = d.bool(forKey: "autoFocus")
        hideOnStart = d.bool(forKey: "hideOnStart")
        showOnFinish = d.bool(forKey: "showOnFinish")
        sound = d.bool(forKey: "sound")
        alarm = d.string(forKey: "alarm") ?? "chime"
        volume = d.double(forKey: "volume")
        tick = d.bool(forKey: "tick")
        notify = d.bool(forKey: "notify")
        petOn = d.bool(forKey: "petOn")
        petAlways = d.bool(forKey: "petAlways")
        petRoam = d.bool(forKey: "petRoam")
        petClock = d.bool(forKey: "petClock")
        petSize = d.double(forKey: "petSize")
        petPlace = d.string(forKey: "petPlace") ?? "bottom"
        petSide = d.string(forKey: "petSide") ?? "left"
        petRange = d.string(forKey: "petRange") ?? "edge"
        petDisplay = d.string(forKey: "petDisplay") ?? "main"
        petHomeX = d.double(forKey: "petHomeX")
        petFreeY = d.double(forKey: "petFreeY")
        theme = d.string(forKey: "theme") ?? "mocha"
        catColor = d.string(forKey: "catColor") ?? "blue"
        mascot = d.string(forKey: "mascot") ?? "cat"
        task = d.string(forKey: "task") ?? ""
        dailyGoal = max(1, d.integer(forKey: "dailyGoal"))
        captureKey = d.string(forKey: "captureKey") ?? "opt-space"
        petReact = d.bool(forKey: "petReact")
        remindMorning = d.bool(forKey: "remindMorning")
        morningAt = d.integer(forKey: "morningAt")
        remindEvening = d.bool(forKey: "remindEvening")
        eveningAt = d.integer(forKey: "eveningAt")
        streak = d.integer(forKey: "streak")
        lastGoalDate = d.string(forKey: "lastGoalDate") ?? ""
        statDate = d.string(forKey: "statDate") ?? ""
        todayCount = d.integer(forKey: "todayCount")
        todayMinutes = d.integer(forKey: "todayMinutes")
        totalCount = d.integer(forKey: "totalCount")
        rollStatsIfNewDay()
    }

    private static func day(_ offset: Int = 0) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date())
    }
    private static func today() -> String { day() }

    /// The streak as it stands now: it only counts if the goal was met today or yesterday.
    var liveStreak: Int {
        lastGoalDate == Self.day() || lastGoalDate == Self.day(-1) ? streak : 0
    }
    var goalMetToday: Bool { lastGoalDate == Self.day() }

    func rollStatsIfNewDay() {
        let t = Self.today()
        if statDate != t { statDate = t; todayCount = 0; todayMinutes = 0 }
    }

    func recordFocus(minutes: Int) {
        rollStatsIfNewDay()
        todayCount += 1
        todayMinutes += minutes
        totalCount += 1
        if todayCount >= dailyGoal && lastGoalDate != Self.day() {
            streak = lastGoalDate == Self.day(-1) ? streak + 1 : 1
            lastGoalDate = Self.day()
        }
    }

    func resetPetPosition() {
        let D = Self.defaults
        petHomeX = D["petHomeX"] as! Double; petFreeY = D["petFreeY"] as! Double
        petRange = D["petRange"] as! String; petDisplay = D["petDisplay"] as! String
        petSide = D["petSide"] as! String; petPlace = D["petPlace"] as! String
    }

    func clearStats() { todayCount = 0; todayMinutes = 0; totalCount = 0 }

    func restoreDefaults() {
        let D = Self.defaults
        focusMin = D["focusMin"] as! Int; shortMin = D["shortMin"] as! Int; longMin = D["longMin"] as! Int
        roundsPerSet = D["roundsPerSet"] as! Int
        autoBreak = D["autoBreak"] as! Bool; autoFocus = D["autoFocus"] as! Bool
        hideOnStart = D["hideOnStart"] as! Bool; showOnFinish = D["showOnFinish"] as! Bool
        sound = D["sound"] as! Bool; alarm = D["alarm"] as! String; volume = D["volume"] as! Double
        tick = D["tick"] as! Bool; notify = D["notify"] as! Bool
        dailyGoal = D["dailyGoal"] as! Int
        captureKey = D["captureKey"] as! String; petReact = D["petReact"] as! Bool
        remindMorning = D["remindMorning"] as! Bool; morningAt = D["morningAt"] as! Int
        remindEvening = D["remindEvening"] as! Bool; eveningAt = D["eveningAt"] as! Int
        petOn = D["petOn"] as! Bool; petAlways = D["petAlways"] as! Bool; petRoam = D["petRoam"] as! Bool
        petClock = D["petClock"] as! Bool; petSize = D["petSize"] as! Double
        resetPetPosition()
        theme = D["theme"] as! String; catColor = D["catColor"] as! String; mascot = D["mascot"] as! String
    }
}
