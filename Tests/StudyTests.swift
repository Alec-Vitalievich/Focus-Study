import Foundation

/// Opens a save written by Petal Study 1.0.0. Add a file for each release that changes the saved data.
func checkSaves() throws {
    let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Saves/1.0.0.json")
    let old = try Data(contentsOf: file)
    let p = try JSONDecoder().decode(Profile.self, from: old)
    precondition(p.name == "Fern" && p.look.hair == 2 && p.look.outfit == .mint && p.place == .library)
    precondition(p.balance == 270 && p.owned.contains(.lamp) && p.setup == [.left: .lamp, .right: .mug])
    precondition(p.subject.name == "Reading" && p.subjects[2].archived && p.history[0].coins == 20 && p.savedSeconds == 10)
    precondition(p.mode == .rest && p.focusMinutes == 45 && p.breakMinutes == 10 && p.current?.earnedTime == 100)
    precondition(p.blocking && p.alerts && !p.petals && p.music && p.sharing)
    // Added after 1.0.0, so the old save doesn’t have it.
    precondition(!p.alertsOffered)
    var offered = p
    offered.alertsOffered = true
    offered = try JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(offered))
    precondition(offered.alertsOffered)
    // Every property must be read back, so a new one has to be added to init(from:).
    precondition(Mirror(reflecting: p).children.count == 20)

    let json = try JSONSerialization.jsonObject(with: old) as! [String: Any]
    func open(without keys: String...) throws -> Profile {
        try JSONDecoder().decode(Profile.self, from: JSONSerialization.data(withJSONObject: json.filter { !keys.contains($0.key) }))
    }
    let missing = try open(without: "name", "look", "place", "setup", "mode", "focusMinutes", "breakMinutes", "blocking",
                           "alerts", "petals", "music", "savedSeconds", "sharing", "current")
    precondition(missing.balance == 270 && missing.history.count == 1 && missing.selected == p.selected)
    precondition(missing.name == "Mika" && missing.focusMinutes == 25 && missing.petals && missing.current == nil)
    // A file without coins or history is not a Petal Study save.
    precondition((try? open(without: "balance")) == nil && (try? open(without: "history")) == nil)
}

func checkBackup() throws {
    func isRejected(_ backup: Backup) -> Bool { (try? Backup.read(JSONEncoder().encode(backup))) == nil }
    var p = Profile()
    p.balance = 500
    precondition(p.buy(.lamp))
    p.put(.lamp, in: .left)
    p.begin(at: Date(timeIntervalSinceReferenceDate: 0))
    _ = p.finish(at: Date(timeIntervalSinceReferenceDate: 600))
    p.begin(at: Date(timeIntervalSinceReferenceDate: 700))
    p.sharing = true
    p.blocking = true
    let back = try Backup.read(JSONEncoder().encode(Backup(profile: p)))
    precondition(back.balance == p.balance && back.owned == p.owned && back.setup == p.setup && back.subjects == p.subjects)
    precondition(back.history.map(\.id) == p.history.map(\.id) && back.current == nil && !back.sharing && !back.blocking)
    precondition(isRejected(Backup(version: 2, profile: p)) && isRejected(Backup(format: "Other", profile: p)))
    var broken = p
    broken.selected = UUID()
    precondition(isRejected(Backup(profile: broken)))
    broken = p
    broken.owned = []
    precondition(isRejected(Backup(profile: broken)))
    // The app's own save file isn't a backup.
    precondition((try? Backup.read(JSONEncoder().encode(p))) == nil)
}

@main struct StudyTests {
    static func main() throws {
        var p = Profile()
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        cal.firstWeekday = 2
        // Sunday night, on both a week and a month boundary.
        let now = ISO8601DateFormatter().date(from: "2026-05-31T23:59:30Z")!
        p.minutes = 2
        p.begin(at: now)
        precondition(p.coinsSoFar(p.current!, at: now + 35) == 1)
        p.current!.pause(now + 40)
        precondition(p.coinsSoFar(p.current!, at: now + 110) == 1)
        precondition(p.current!.remaining(now + 90) == 80)
        p.current!.started = now + 100
        p = try JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(p))
        precondition(p.current!.deadline == now + 180)
        let result = p.finish(at: now + 1200)!
        precondition(result.coins == 4 && result.run.earnedTime == 120)
        precondition(p.finish(at: now + 1201) == nil && p.balance == 124)
        for month in [false, true] {
            let a = Report(p.history, around: now, month: month, calendar: cal)
            let b = Report(p.history, around: now + 130, month: month, calendar: cal)
            precondition(a.total == 30 && b.total == 90)
            precondition(a.days.last?.time == 30 && b.days.first?.time == 90)
            precondition(b.totals[p.selected] == 90)
        }
        p.mode = .rest
        p.blocking = true
        p.begin(at: now)
        precondition(p.current!.protected == false && p.minutes == 5)
        precondition(p.finish(at: now + 300)?.coins == 0 && p.history.count == 1)
        p.mode = .focus
        p.selected = p.subjects[1].id
        p.begin(at: now)
        precondition(p.coinsSoFar(p.current!, at: now + 60) == 3)
        precondition(p.finish(at: now + 60)?.coins == 3)
        p.blocking = false
        for i in 0...1 {
            p.begin(at: now)
            precondition(p.finish(at: now + 15)?.coins == i)
        }
        precondition(p.balance == 128)
        precondition(p.buy(.nightstand) && !p.buy(.nightstand) && !p.buy(.kitten))
        p.put(.nightstand, in: .floor)
        p.put(.nightstand, in: .corner)
        p.put(.kitten, in: .left)
        precondition(p.setup[.floor] == nil && p.setup[.corner] == .nightstand && p.setup[.left] == .books)
        p.minutes = 0
        precondition(p.minutes == 1)
        p.minutes = 241
        precondition(p.minutes == 240 && p.breakMinutes == 5)
        try checkSaves()
        try checkBackup()
        print("Passed study, break, older save, backup, relaunched timer, reward, purchase, placement, tag, day, week and month checks.")
    }
}
