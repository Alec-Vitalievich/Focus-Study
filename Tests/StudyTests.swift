import Foundation

/// Opens saves written by older versions, when the app was called Petal Study. Add a file for each release that changes the saved data.
func checkSaves() throws {
    // Any buddy has an app icon.
    for _ in 0..<300 {
        let parts = Look.surprise(from: [.peach]).icon.split(separator: "-")
        precondition(Look.iconCuts.contains(parts[1..<(parts.count - 2)].joined(separator: "-")))
    }
    let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Saves/1.0.0.json")
    let old = try Data(contentsOf: file)
    let p = try JSONDecoder().decode(Profile.self, from: old)
    precondition(p.name == "Fern" && p.look.hair == .buns && p.look.fringe == .parted && p.look.outfit == .mint && p.place == .library)
    precondition(p.balance == 270 && p.owned.isSuperset(of: [.lamp, .lowTable]) && p.decor.map(\.item) == [.lowTable, .lamp, .mug])
    // The two desk places became two places on the study table.
    precondition(p.decor[1].on == .lowTable && p.decor[1].spot.x < 0 && p.decor[2].spot.x > 0 && p.seats.isEmpty && p.treat == nil)
    precondition(p.subject.name == "Reading" && p.subjects[2].archived && p.history[0].coins == 20 && p.savedSeconds == 10)
    precondition(p.mode == .rest && p.focusMinutes == 45 && p.breakMinutes == 10 && p.current?.earnedTime == 100)
    precondition(p.alerts && !p.petals && p.music)
    // Added after 1.0.0, so the old save doesn’t have it.
    precondition(!p.alertsOffered && p.goals.isEmpty && p.dailyGoal == 0 && p.usable)
    precondition(p.goalDay(at: Date()) == nil && p.streak(at: Date()) == Streak())
    var offered = p
    offered.alertsOffered = true
    offered = try JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(offered))
    precondition(offered.alertsOffered)
    let goalFile = file.deletingLastPathComponent().appendingPathComponent("1.3.0.json")
    let recent = try JSONDecoder().decode(Profile.self, from: Data(contentsOf: goalFile))
    precondition(recent.goals == [Goal(from: Date(timeIntervalSinceReferenceDate: 800020800), minutes: 30),
                                  Goal(from: Date(timeIntervalSinceReferenceDate: 800193600), minutes: 0)] && recent.usable)
    let last = try JSONDecoder().decode(Profile.self, from: Data(contentsOf: file.deletingLastPathComponent().appendingPathComponent("1.6.0.json")))
    precondition(last.name == "Clover" && last.balance == 430 && last.place == .tea && last.gifts == [3] && last.drift == .butterflies && last.hasSet(.spring) && last.usable)
    precondition(last.look.skin == 0x98593B && last.look.hair == .waves && last.look.color == 0xEE9CB0 && last.look.eyes == .lashes && last.look.tie == .bow)
    precondition(last.look.outfit == .kimono && last.look.extra == .headphones && last.streak(at: Date(timeIntervalSinceReferenceDate: 820002000)).best == 1)
    precondition(Set(last.decor.map(\.item)) == [.lowTable, .seat, .blossomTree, .moon, .tulips] && last.placed(.moon)?.on == .lowTable && last.music && last.tune == nil && last.floor == .boards && last.floorColour == 0)
    let town = try JSONDecoder().decode(Profile.self, from: Data(contentsOf: file.deletingLastPathComponent().appendingPathComponent("2.0.0.json")))
    precondition(town.name == "Hazel" && town.balance == 610 && town.wall == 3 && town.paint == ["tatamiBed": 2] && town.roomSeat == .tatamiBed && town.treat == .matcha)
    precondition(town.decor.count == 6 && town.placed(.lamp)?.on == .lowTable && town.placed(.tatamiBed)?.spot == Spot(x: 0.2, y: 0.85) && town.seats == ["Tea": 5])
    precondition(town.look.hair == .long && town.look.fringe == .swept && town.floor == .boards && town.floorColour == 0 && town.usable)
    let quiet = try JSONDecoder().decode(Profile.self, from: Data(contentsOf: file.deletingLastPathComponent().appendingPathComponent("2.1.0.json")))
    precondition(quiet.name == "Juniper" && quiet.balance == 740 && quiet.floor == .herringbone && quiet.floorColour == 2 && quiet.placed(.teaSet)?.on == .desk && quiet.usable)
    precondition(quiet.rounds == 1 && quiet.exams.isEmpty && quiet.subject.name == "Math" && quiet.subject.note == nil && quiet.focusMinutes == 40)
    // A timer that was running during the update still ends once, with nothing after it.
    var updated = quiet
    precondition(updated.current?.rounds == nil && updated.advance(to: Date(timeIntervalSinceReferenceDate: 820_020_000))?.coins == 80 && updated.current == nil && updated.history.count == 2)
    // App block and Friends went away in 2.3.0. What they saved is left behind, and the rounds they were on carry on at the usual rate.
    let block = try JSONDecoder().decode(Profile.self, from: Data(contentsOf: file.deletingLastPathComponent().appendingPathComponent("2.2.0.json")))
    precondition(block.name == "Wren" && block.usable && block.rounds == 2 && block.exams.map(\.name) == ["Biology exam"] && block.subject.note == "Chapter 4, question 7" && block.sound == nil)
    updated = block
    let whole = updated.advance(to: Date(timeIntervalSinceReferenceDate: 820_020_000))
    precondition(whole?.coins == 160 && whole?.studied == 4800 && updated.balance == 900 && updated.history.count == 3 && updated.current == nil)
    // 2.4.0 had a reminder without days.
    let reminded = try JSONDecoder().decode(Profile.self, from: Data(contentsOf: file.deletingLastPathComponent().appendingPathComponent("2.4.0.json")))
    precondition(reminded.reminder == 1050 && reminded.reminderDays == nil && reminded.sound == "rain" && reminded.usable)
    // A 2.2.0 backup made during a session.
    let kept = try JSONSerialization.data(withJSONObject: ["format": Backup.kind, "version": 3, "profile": JSONSerialization.jsonObject(with: JSONEncoder().encode(block))])
    let reopened = try Backup.read(kept)
    precondition(reopened.current == nil && reopened.balance == 740)
    // Every property must be read back, so a new one has to be added to init(from:).
    precondition(Mirror(reflecting: p).children.count == 35)

    let json = try JSONSerialization.jsonObject(with: old) as! [String: Any]
    func open(without keys: String...) throws -> Profile {
        try JSONDecoder().decode(Profile.self, from: JSONSerialization.data(withJSONObject: json.filter { !keys.contains($0.key) }))
    }
    let missing = try open(without: "name", "look", "place", "setup", "mode", "focusMinutes", "breakMinutes",
                           "alerts", "petals", "music", "savedSeconds", "current")
    precondition(missing.balance == 270 && missing.history.count == 1 && missing.selected == p.selected)
    precondition(missing.name == "Mika" && missing.focusMinutes == 25 && missing.petals && missing.current == nil)
    // A file without coins or history is not a Petal Study save.
    precondition((try? open(without: "balance")) == nil && (try? open(without: "history")) == nil)
}

/// Putting a journal session right.
func checkCorrections() {
    var p = Profile()
    let day = Calendar.current.startOfDay(for: Date(timeIntervalSinceReferenceDate: 820_000_000))
    let morning = day.addingTimeInterval(9 * 3600)
    p.setGoal(60, at: morning)
    p.minutes = 90
    p.begin(at: morning)
    p.current!.pause(morning + 1800)
    p.current!.started = morning + 3600
    _ = p.finish(at: morning + 3600 + 3600)
    p.minutes = 10
    p.begin(at: morning + 20000)
    _ = p.finish(at: morning + 20600)
    let long = p.history[0], short = p.history[1], today = Calendar.current.wholeDay(morning)
    precondition(p.sessions(in: today).map(\.id) == [short.id, long.id] && p.sessions(in: Calendar.current.wholeDay(day - 5)).isEmpty)
    precondition(p.goalDay(at: morning)!.met && p.balance == 320 && long.length == 5400)
    // Only the task changes, down to the odd seconds.
    p.correct(long.id, subject: p.subjects[1].id)
    precondition(p.history[0].spans == long.spans && p.history[0].subject == p.subjects[1].id && p.history[1] == short)
    // The extra time comes off the end: ten minutes are left of the part after the pause.
    p.correct(long.id, subject: p.subjects[1].id, seconds: 2400)
    precondition(p.history[0].spans == [WorkSpan(start: morning, duration: 1800), WorkSpan(start: morning + 3600, duration: 600)] && !p.goalDay(at: morning)!.met)
    p.correct(long.id, subject: p.subjects[1].id, seconds: 1200)
    precondition(p.history[0].spans == [WorkSpan(start: morning, duration: 1200)] && p.history[0].coins == 180)
    // It never grows, and nonsense changes nothing.
    p.correct(long.id, subject: p.subjects[1].id, seconds: 9000)
    p.correct(long.id, subject: UUID(), seconds: 60)
    p.correct(long.id, subject: p.subjects[1].id, seconds: 0)
    precondition(p.history[0].length == 1200 && p.history[0].subject == p.subjects[1].id && p.usable)
    p.deleteSession(long.id)
    precondition(p.history == [short] && p.balance == 320 && p.usable && p.goalDay(at: morning)!.seconds == 600)
}

func checkForgottenSessions() {
    var p = Profile()
    let noon = Calendar.current.startOfDay(for: Date(timeIntervalSinceReferenceDate: 820_000_000)).addingTimeInterval(12 * 3600)
    func span(_ from: Double, _ minutes: Double) -> WorkSpan { WorkSpan(start: noon + from * 60, duration: minutes * 60) }
    p.minutes = 30
    p.begin(at: noon - 3600)
    _ = p.finish(at: noon - 1800)
    let timed = p.history[0], coins = p.balance
    precondition(p.objection(to: span(-90, 30), at: noon) == nil && p.objection(to: span(-30, 30), at: noon) == nil)
    precondition(p.objection(to: span(-90, 31), at: noon) != nil && p.objection(to: span(-31, 5), at: noon) != nil && p.objection(to: span(-10, 11), at: noon) != nil)
    p.addSession(span(-31, 5), subject: p.selected, at: noon)
    p.addSession(span(-90, 30), subject: UUID(), at: noon)
    precondition(p.history == [timed])
    p.setGoal(60, at: noon)
    p.addSession(span(-90, 30), subject: p.subjects[1].id, at: noon)
    precondition(p.history.count == 2 && p.history[1] == timed && p.history[0].subject == p.subjects[1].id && p.balance == coins && p.goalDay(at: noon)!.met && p.usable)
    // The timer that’s running now, with a pause before.
    p.begin(at: noon)
    p.current!.pause(noon + 300)
    p.current!.started = noon + 900
    precondition(p.objection(to: span(5, 10), at: noon + 1200) == nil && p.objection(to: span(4, 2), at: noon + 1200) != nil && p.objection(to: span(14, 3), at: noon + 1200) != nil)
}

func checkReminders() {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Europe/London")!
    // The clocks go back on 25 October 2026.
    let morning = cal.date(from: DateComponents(year: 2026, month: 10, day: 23, hour: 9))!
    var p = Profile()
    precondition(p.reminders(at: morning, calendar: cal).isEmpty)
    p.reminder = 17 * 60 + 30
    var list = p.reminders(at: morning, calendar: cal)
    precondition(list.count == 7 && list.allSatisfy { cal.dateComponents([.hour, .minute], from: $0.date) == DateComponents(hour: 17, minute: 30) })
    precondition(cal.isDate(list[0].date, inSameDayAs: morning) && Set(list.map { cal.startOfDay(for: $0.date) }).count == 7 && list[0].words.hasPrefix("Mika has kept"))
    // Too late today.
    precondition(Set(p.reminders(at: morning + 9 * 3600, calendar: cal).map { cal.component(.day, from: $0.date) }) == Set(24...30))
    p.exams = [Exam(name: "Biology exam", day: Exam.midday(morning + 86400 * 2, calendar: cal))]
    list = p.reminders(at: morning, calendar: cal)
    precondition(list[0].words.hasPrefix("Biology exam in 2 days.") && list[1].words.hasPrefix("Biology exam tomorrow.") && list[3].words.hasPrefix("Mika"))
    // Study counts from the moment the timer starts, a break doesn’t.
    p.mode = .rest
    p.begin(at: morning)
    precondition(p.reminders(at: morning, calendar: cal).count == 7)
    _ = p.finish(at: morning + 60)
    p.mode = .focus
    p.begin(at: morning + 60)
    precondition(!p.reminders(at: morning + 90, calendar: cal).contains { cal.isDate($0.date, inSameDayAs: morning) })
    _ = p.finish(at: morning + 600)
    precondition(!p.reminders(at: morning + 700, calendar: cal).contains { cal.isDate($0.date, inSameDayAs: morning) } && p.usable)
    // The 23rd is a Friday. Without the weekend, and then on Fridays only.
    p.toggleReminder(on: 7)
    p.toggleReminder(on: 1)
    precondition(p.reminders(at: morning + 700, calendar: cal).map { cal.component(.day, from: $0.date) } == [26, 27, 28, 29, 30] && p.usable)
    (2...5).forEach { p.toggleReminder(on: $0) }
    p.toggleReminder(on: 6)
    precondition(p.reminderDays == [6] && p.reminders(at: morning + 700, calendar: cal).map { cal.component(.day, from: $0.date) } == [30])
    (1...7).filter { $0 != 6 }.forEach { p.toggleReminder(on: $0) }
    precondition(p.reminderDays == nil)
    p.reminderDays = [8]
    precondition(!p.usable)
    p.reminderDays = nil
    p.reminder = 1440
    precondition(!p.usable)
}

func checkBackup() throws {
    func isRejected(_ backup: Backup) -> Bool { (try? Backup.read(JSONEncoder().encode(backup))) == nil }
    var p = Profile()
    p.balance = 500
    precondition(p.buy(.lamp))
    p.place(.lamp, at: Spot(x: 0.42, y: 0.8))
    p.wall = 3
    p.paint = ["lowTable": 2]
    p.seats = ["Tea": 5]
    p.met = ["sol": 4]
    p.roomSeat = .lowTable
    (p.floor, p.floorColour) = (.checks, 4)
    p.begin(at: Date(timeIntervalSinceReferenceDate: 0))
    _ = p.finish(at: Date(timeIntervalSinceReferenceDate: 600))
    p.begin(at: Date(timeIntervalSinceReferenceDate: 700))
    (p.sound, p.reminder, p.reminderDays) = ("rain", 1050, [2, 4])
    p.setGoal(30, at: Date(timeIntervalSinceReferenceDate: 0))
    p.setGoal(45, at: Date(timeIntervalSinceReferenceDate: 400000))
    let back = try Backup.read(JSONEncoder().encode(Backup(profile: p)))
    precondition(back.balance == p.balance && back.owned == p.owned && back.decor == p.decor && back.subjects == p.subjects)
    precondition(back.wall == 3 && back.paint == p.paint && back.seats == p.seats && back.met == p.met && back.roomSeat == .lowTable)
    precondition(back.floor == .checks && back.floorColour == 4 && Profile().floor == .boards)
    // Backups from 2.0.0 still open.
    precondition((try? Backup.read(JSONEncoder().encode(Backup(version: 2, profile: p)))) != nil)
    precondition(back.history.map(\.id) == p.history.map(\.id) && back.current == nil && back.sound == "rain" && back.reminder == 1050 && back.reminderDays == [2, 4])
    precondition(p.goals.count == 2 && back.goals == p.goals)
    for goals in [[Goal(from: .now, minutes: -1)], [Goal(from: .now, minutes: 1441)], Array(p.goals.reversed()), [p.goals[0], p.goals[0]]] {
        var wrong = p
        wrong.goals = goals
        precondition(isRejected(Backup(profile: wrong)))
    }
    precondition(isRejected(Backup(version: 4, profile: p)) && isRejected(Backup(format: "Other", profile: p)))
    var broken = p
    broken.selected = UUID()
    precondition(isRejected(Backup(profile: broken)))
    broken = p
    broken.owned = []
    precondition(isRejected(Backup(profile: broken)))
    // The app's own save file isn't a backup.
    precondition((try? Backup.read(JSONEncoder().encode(p))) == nil)
}

/// Every colour keeps its brightness, so the contrast that was checked for the rose look stays the same.
func checkLook() throws {
    let shades = [(0x54372F, 0xFFFAF0), (0x89685B, 0xFFFDF8), (0xCF5569, 0xFFE1E1), (0xFFFFFF, 0xCF5569), (0xF6E6D9, 0x211613), (0xCDB2A3, 0x30221D), (0xFF9DAA, 0x4C2C2E)]
    var looks = AppLook.Theme.allCases.map { theme in
        var look = AppLook()
        look.theme = theme
        return look
    }
    for custom in [0xFFFF00, 0x00FF00, 0x0000FF, 0xFF0000, 0x000000, 0xFFFFFF, 0x808080] {
        var look = AppLook()
        look.theme = .custom
        look.custom = custom
        looks.append(look)
    }
    for look in looks {
        for (words, page) in shades {
            let before = Shade(words).contrast(Shade(page)), after = Shade(look.tint(words)).contrast(Shade(look.tint(page)))
            precondition(abs(after - before) / before < 0.05, "\(look.theme) \(String(words, radix: 16)) on \(String(page, radix: 16)): \(before) became \(after)")
        }
        let copy = try JSONDecoder().decode(AppLook.self, from: JSONEncoder().encode(look))
        precondition(copy == look)
    }
    precondition(AppLook().tint(0xC52E61) == 0xC52E61 && looks[1].tint(0xC52E61) != 0xC52E61)
    precondition(looks[1].tint(0xFFFFFF) == 0xFFFFFF && looks[1].tint(0) == 0)
    // Green stays green, unless green is the chosen colour.
    let sage = looks[AppLook.Theme.allCases.firstIndex(of: .sage)!]
    precondition(looks[1].tint(0x418573) == 0x418573 && sage.tint(0x418573) != 0x418573)
    // Every green stays with the others.
    var blue = AppLook()
    blue.theme = .custom
    blue.custom = 0x52D6FC
    for green in [0x418573, 0x4A9580, 0x80C9AF, 0xDEF1E7, 0x26443A, 0xBFE5D1] {
        precondition(blue.tint(green) == green && sage.tint(green) != green)
    }
    let unknown = try JSONDecoder().decode(AppLook.self, from: Data(#"{"theme":"Neon","text":"Book","custom":-4}"#.utf8))
    precondition(unknown.theme == .original && unknown.text == .book && unknown.custom == nil && unknown.size == .standard)
}

func checkShop() throws {
    // Every item has a place in the shop: free, for sale, in one seasonal set, or a gift.
    precondition(Set(Item.allCases.filter(\.free)) == [.books, .mug, .peach, .mint, .blue, .lowTable])
    let sets = Season.allCases.flatMap(\.items)
    precondition(Set(sets).count == 16 && sets.allSatisfy { $0.gift == nil && !$0.free })
    for season in Season.allCases { precondition(Set(season.items.map(\.kind)).count == 4 && season.items.allSatisfy { $0.season == season }) }
    precondition(Set(Season.allCases.map(\.drift)).count == 4 && !Season.allCases.map(\.drift).contains(.petals))

    let cal = Calendar(identifier: .gregorian)
    func season(_ month: Int, _ region: String?) -> Season {
        Season.at(cal.date(from: DateComponents(year: 2026, month: month, day: 15))!, region: region, calendar: cal)
    }
    precondition((1...12).map { season($0, "GB") } == [.winter, .winter, .spring, .spring, .spring, .summer, .summer, .summer, .autumn, .autumn, .autumn, .winter])
    precondition(season(12, "AU") == .summer && season(4, "NZ") == .autumn && season(7, "ZA") == .winter && season(10, "BR") == .spring && season(1, nil) == .winter)
    let buddhist = Season.at(cal.date(from: DateComponents(year: 2026, month: 12, day: 25))!, region: "TH", calendar: Calendar(identifier: .buddhist))
    precondition(buddhist == .winter)

    var p = Profile()
    p.balance = 120
    precondition(p.drifts == [.petals] && !p.buy(.melon, in: .winter) && p.balance == 120)
    precondition(p.buy(.melon, in: .summer) && p.balance == 0 && !p.buy(.melon, in: .summer))
    p.balance = 5000
    for item in Season.summer.items.dropFirst() { precondition(p.buy(item)) }
    precondition(p.balance == 5000 - 640 && p.hasSet(.summer) && p.drifts == [.petals, .fireflies])
    precondition(!p.buy(.trophy) && !p.buy(.goldStar) && !p.owned.contains(.moonrobe))

    precondition(p.waitingGifts(Streak(current: 0, best: 2)).isEmpty)
    let week = Streak(current: 1, best: 7)
    precondition(p.waitingGifts(week).map(\.days) == [3, 7])
    let coins = p.balance
    precondition(p.open(StreakGift.all[0], streak: week) && !p.open(StreakGift.all[0], streak: week) && p.balance == coins + 60)
    precondition(p.open(StreakGift.all[1], streak: week) && p.owned.contains(.goldStar) && !p.open(StreakGift.all[2], streak: week))
    p.look.extra = .goldStar
    p.drift = .fireflies
    p.place(.melon, at: Spot(x: 0.4, y: 0.8))
    p.place(.surfboard, at: Spot(x: 0.2, y: 0.7))
    let back = try Backup.read(JSONEncoder().encode(Backup(profile: p)))
    precondition(back.gifts == [3, 7] && back.drift == .fireflies && back.look == p.look && back.owned == p.owned && back.decor == p.decor && back.treat == p.treat)
    precondition(back.waitingGifts(week).isEmpty)
}

func checkRounds() throws {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Australia/Adelaide")!
    let start = cal.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 9))!
    func fresh(_ rounds: Int = 3) -> Profile {
        var p = Profile()
        (p.focusMinutes, p.breakMinutes, p.rounds) = (25, 5, rounds)
        p.begin(at: start)
        return p
    }
    // One at a time, as the app sees them while it’s open.
    var p = fresh()
    precondition(p.current?.rounds == Rounds(count: 3, focus: 1500, rest: 300))
    precondition(p.current!.phases.map(\.mode) == [.focus, .rest, .focus, .rest, .focus])
    precondition(p.current!.phases.map { $0.end.timeIntervalSince(start) / 60 } == [25, 30, 55, 60, 85])
    precondition(p.advance(to: start + 1499) == nil && p.mode == .focus)
    precondition(p.advance(to: start + 1500.4) == nil && p.mode == .rest && p.balance == 170 && p.history.count == 1)
    precondition(p.current?.started == start + 1500 && p.current?.rounds?.number == 1 && p.current?.rounds?.coins == 50)
    // Changing the timer’s times doesn’t touch rounds that have begun.
    (p.focusMinutes, p.breakMinutes, p.rounds) = (60, 20, 1)
    p = try JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(p))
    precondition(p.advance(to: start + 1801) == nil && p.mode == .focus && p.current?.rounds?.number == 2 && p.current?.duration == 1500)
    precondition(p.advance(to: start + 3600) == nil && p.current?.rounds?.number == 3 && p.mode == .focus)
    let end = p.advance(to: start + 5100)!
    precondition(end.coins == 150 && end.studied == 4500 && p.current == nil && p.mode == .focus && p.balance == 270 && p.history.count == 3)
    // All at once, after the app was closed.
    var q = fresh()
    q.setGoal(30, at: start, calendar: cal)
    let late = q.advance(to: start + 90000, calendar: cal)!
    precondition(late.coins == 150 && late.studied == 4500 && late.goal == 30 && q.history.map(\.spans) == p.history.map(\.spans) && q.balance == 270)
    precondition(q.goalDay(at: start, calendar: cal)?.seconds == 4500)
    // A pause moves everything after it, and nothing runs out meanwhile.
    p = fresh(2)
    p.current!.pause(start + 600)
    precondition(p.current!.phases.isEmpty && p.advance(to: start + 90000) == nil && p.current?.earnedTime == 600)
    p.current!.started = start + 1000
    precondition(p.current!.phases.map { $0.end.timeIntervalSince(start) } == [1900, 2200, 3700])
    // Skipping a break.
    p.skipBreak(at: start + 1200)
    precondition(p.mode == .focus && p.current?.rounds?.number == 1)
    _ = p.advance(to: start + 1900)
    p.skipBreak(at: start + 1960)
    precondition(p.mode == .focus && p.current?.rounds?.number == 2 && p.current?.started == start + 1960)
    // Stopping early keeps what was earned, in a session or in a break.
    precondition(p.finish(at: start + 2560)!.coins == 70 && p.history.count == 2)
    p = fresh()
    _ = p.advance(to: start + 1500)
    let stopped = p.finish(at: start + 1600)!
    precondition(stopped.coins == 50 && stopped.studied == 1500 && p.current == nil && p.mode == .focus && p.balance == 170)
    // A single session, a break and a session with its own length have no rounds.
    precondition(fresh(1).current?.rounds == nil && fresh(1).current?.phases.count == 1)
    p = Profile()
    p.rounds = 4
    p.mode = .rest
    p.begin(at: start)
    precondition(p.current?.rounds == nil && p.advance(to: start + 300)?.run.mode == .rest && p.mode == .rest)
    p.mode = .focus
    p.begin(at: start, seconds: 600)
    precondition(p.current?.rounds == nil)
    for wrong in [0, 7] {
        p.rounds = wrong
        precondition(!p.usable)
    }
}

func checkExams() throws {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Australia/Adelaide")!
    func day(_ d: Int, _ hour: Int = 9, month: Int = 10) -> Date { cal.date(from: DateComponents(year: 2026, month: month, day: d, hour: hour))! }
    var p = Profile()
    precondition(p.nextExam(at: day(1), calendar: cal) == nil)
    // The clocks change on 4 October there.
    let biology = Exam(name: "Biology", day: Exam.midday(day(5, 23), calendar: cal), subject: p.selected)
    precondition([1, 3, 4, 5, 6].map { biology.daysLeft(at: day($0, 23), calendar: cal) } == [4, 2, 1, 0, -1])
    precondition([1, 3, 4, 5, 6].map { biology.daysLeft(at: day($0, 0), calendar: cal) } == [4, 2, 1, 0, -1])
    p.exams = [Exam(name: "Essay", day: Exam.midday(day(9), calendar: cal)), biology]
    precondition(p.nextExam(at: day(5, 22), calendar: cal)?.name == "Biology" && p.nextExam(at: day(6), calendar: cal)?.name == "Essay" && p.nextExam(at: day(10), calendar: cal) == nil)
    for d in [1, 3, 5] { p.history.append(Entry(id: UUID(), subject: p.selected, spans: [WorkSpan(start: day(d), duration: 600)], coins: 0)) }
    p.history.append(Entry(id: UUID(), subject: p.subjects[1].id, spans: [WorkSpan(start: day(5), duration: 600)], coins: 0))
    precondition(p.recentStudy(for: biology, at: day(7), calendar: cal) == 1800 && p.recentStudy(for: biology, at: day(8), calendar: cal) == 1200 && p.recentStudy(for: p.exams[0], at: day(8), calendar: cal) == 0)
    p.setNote("  Chapter 4, question 7 \n", for: p.selected)
    precondition(p.subject.note == "Chapter 4, question 7")
    let back = try Backup.read(JSONEncoder().encode(Backup(profile: p)))
    precondition(back.exams == p.exams && back.subject.note == p.subject.note)
    p.setNote("   ", for: p.selected)
    precondition(p.subject.note == nil)
    p.exams.append(biology)
    precondition(!p.usable)
    precondition([-3, -1, 0, 1, 12].map(countdownText) == ["3 days ago", "yesterday", "today", "tomorrow", "in 12 days"])
}

func checkText() {
    precondition(coinText(0) == "0 coins" && coinText(1) == "1 coin" && coinText(2) == "2 coins")
    precondition(timeText(0) == "0m" && timeText(59) == "59s" && timeText(59.9) == "59s" && timeText(60) == "1m" && timeText(3599) == "59m")
}

func checkTextSize() {
    typealias Size = AppLook.Size
    // Phones come with 1, so nothing changes for most people. The rest follows the phone up to what fits.
    precondition(Size.allCases.allSatisfy { $0.scale(phone: 1, limit: 1.2) == $0.factor && $0.scale(phone: 1, limit: 1.5) == $0.factor })
    precondition(Size.standard.scale(phone: 1.35, limit: 1.5) == 1.35 && Size.standard.scale(phone: 3.1, limit: 1.5) == 1.5)
    precondition(Size.largest.scale(phone: 1.35, limit: 1.2) == 1.2 && Size.small.scale(phone: 0.82, limit: 1.5) == 0.8)
}

func checkGoals() {
    func calendar(_ zone: String) -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: zone)!
        return cal
    }
    let cal = calendar("Europe/London")
    func at(_ day: Int, _ hour: Int = 9, _ minute: Int = 0, month: Int = 6, in c: Calendar? = nil) -> Date {
        (c ?? cal).date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }
    func entry(_ start: Date, _ minutes: Double) -> Entry {
        Entry(id: UUID(), subject: UUID(), spans: [WorkSpan(start: start, duration: minutes * 60)], coins: 0)
    }

    // Off by default. Time before the first goal doesn’t count towards a streak.
    var p = Profile()
    precondition(p.goals.isEmpty && p.goalDay(at: at(1), calendar: cal) == nil && p.streak(at: at(1), calendar: cal) == Streak())
    p.history = [entry(at(1), 60), entry(at(2), 60)]
    p.setGoal(30, at: at(3, 20), calendar: cal)
    precondition(p.goal(on: at(2), calendar: cal) == 0 && p.goal(on: at(3, 0), calendar: cal) == 30)
    precondition(p.streak(at: at(3), calendar: cal) == Streak())
    precondition(p.goalDay(at: at(3), calendar: cal)! == GoalDay(minutes: 30, seconds: 0, end: at(4, 0)))

    // Exact amounts count, anything less doesn’t.
    p.history.append(entry(at(3), 29.9))
    precondition(!p.goalDay(at: at(3, 12), calendar: cal)!.met)
    p.history.append(entry(at(3, 10), 0.1))
    precondition(p.goalDay(at: at(3, 12), calendar: cal)!.met && p.goalDay(at: at(3, 12), calendar: cal)!.fraction == 1)
    precondition(p.streak(at: at(3, 23, 59), calendar: cal) == Streak(current: 1, best: 1))

    // Today doesn’t break the streak until it ends.
    p.history += [entry(at(4), 45), entry(at(5), 30)]
    precondition(p.streak(at: at(5, 12), calendar: cal) == Streak(current: 3, best: 3))
    precondition(p.streak(at: at(6, 23, 59), calendar: cal) == Streak(current: 3, best: 3))
    precondition(p.streak(at: at(7, 0), calendar: cal) == Streak(current: 0, best: 3))
    p.history.append(entry(at(7), 30))
    precondition(p.streak(at: at(7, 12), calendar: cal) == Streak(current: 1, best: 3))
    // The order of the history doesn’t matter, and later entries wait for their day.
    p.history.reverse()
    precondition(p.streak(at: at(7, 12), calendar: cal) == Streak(current: 1, best: 3))
    precondition(p.streak(at: at(4, 12), calendar: cal) == Streak(current: 2, best: 2))

    // Changing the goal leaves earlier days alone.
    p.setGoal(120, at: at(8), calendar: cal)
    precondition(p.goals.count == 2 && p.goal(on: at(7), calendar: cal) == 30 && p.goal(on: at(8), calendar: cal) == 120)
    precondition(p.streak(at: at(8), calendar: cal) == Streak(current: 1, best: 3))
    // Changing it back the same day leaves nothing behind.
    p.setGoal(60, at: at(8, 10), calendar: cal)
    precondition(p.goals.count == 2)
    p.setGoal(30, at: at(8, 11), calendar: cal)
    precondition(p.goals.count == 1 && p.dailyGoal == 30)

    // With today already met, a higher goal starts tomorrow and a lower one starts now.
    p.history.append(entry(at(8), 40))
    p.setGoal(60, at: at(8, 12), calendar: cal)
    precondition(p.dailyGoal == 60 && p.goal(on: at(8), calendar: cal) == 30 && p.goal(on: at(9), calendar: cal) == 60)
    precondition(p.goalDay(at: at(8, 12), calendar: cal)!.met && p.goalDay(at: at(9), calendar: cal)!.minutes == 60)
    p.setGoal(15, at: at(8, 13), calendar: cal)
    precondition(p.goals.count == 2 && p.goal(on: at(8), calendar: cal) == 15 && p.goal(on: at(9), calendar: cal) == 15)
    p.setGoal(30, at: at(8, 14), calendar: cal)
    precondition(p.dailyGoal == 30 && p.goal(on: at(8), calendar: cal) == 15)
    // Turning it off hides it at once and keeps today. Days without a goal don’t continue a streak.
    p.setGoal(0, at: at(8, 15), calendar: cal)
    precondition(p.goalDay(at: at(8, 15), calendar: cal) == nil && p.streak(at: at(8, 15), calendar: cal).current == 2)
    p.history += [entry(at(9), 300), entry(at(10), 300)]
    p.setGoal(30, at: at(10, 20), calendar: cal)
    precondition(p.streak(at: at(10, 21), calendar: cal) == Streak(current: 1, best: 3) && p.usable)
    // Turning it off before today is met applies to today.
    var early = Profile()
    early.setGoal(30, at: at(1), calendar: cal)
    early.setGoal(0, at: at(1, 10), calendar: cal)
    precondition(early.goals.isEmpty)
    early.setGoal(99999, at: at(1), calendar: cal)
    precondition(early.dailyGoal == 1440 && early.usable)

    // A session across midnight is split between its days.
    p = Profile()
    p.setGoal(30, at: at(1), calendar: cal)
    p.history = [entry(at(1, 23, 30), 60)]
    precondition(p.streak(at: at(2, 9), calendar: cal) == Streak(current: 2, best: 2))
    p.history = [entry(at(1, 23, 31), 58)]
    precondition(p.streak(at: at(2, 9), calendar: cal) == Streak())
    precondition(p.goalDay(at: at(2, 9), calendar: cal)!.seconds == 29 * 60)

    // Days with 23 or 25 hours, including places where the clocks change at midnight.
    for (zone, month, day, hours) in [("Europe/London", 3, 29, 23), ("Europe/London", 10, 25, 25), ("America/New_York", 3, 8, 23),
                                      ("America/Santiago", 9, 6, 23), ("Africa/Cairo", 4, 24, 23)] {
        let c = calendar(zone)
        func local(_ d: Int) -> Date { at(d, 12, month: month, in: c) }
        precondition(c.wholeDay(local(day)).duration == Double(hours * 3600), zone)
        p = Profile()
        p.setGoal(30, at: local(day - 1), calendar: c)
        // Runs for the 30 minutes each side of the start of the changed day and the day after.
        p.history = [entry(c.startOfDay(for: local(day)) - 1800, 60), entry(c.startOfDay(for: local(day + 1)) - 1800, 60)]
        precondition(p.streak(at: local(day + 1), calendar: c) == Streak(current: 3, best: 3), zone)
        let report = Report(p.history, around: local(day), month: true, calendar: c)
        precondition(report.days.count == c.range(of: .day, in: .month, for: local(day))!.count, zone)
        precondition(report.days.map(\.time).reduce(0, +) == 7200 && report.days[day - 1].time == 3600, zone)
        precondition(report.days.allSatisfy { $0.date == c.startOfDay(for: $0.date) }, zone)
    }
    // A goal stays on its date after travelling.
    p = Profile()
    p.setGoal(30, at: at(3, 1), calendar: cal)
    for zone in ["America/Los_Angeles", "Asia/Tokyo"] {
        let c = calendar(zone)
        precondition(p.goal(on: at(2, 12, in: c), calendar: c) == 0 && p.goal(on: at(3, 12, in: c), calendar: c) == 30, zone)
    }

    // The receipt mentions the goal only for the session that meets it.
    p = Profile()
    func study(_ start: Date, _ minutes: Int) -> Receipt {
        p.focusMinutes = minutes
        p.begin(at: start)
        return p.finish(at: start + Double(minutes * 60), calendar: cal)!
    }
    precondition(study(at(1), 60).goal == nil)
    p.setGoal(30, at: at(2), calendar: cal)
    let coins = p.balance
    precondition(study(at(2, 9), 20).goal == nil && study(at(2, 10), 10).goal == 30 && study(at(2, 11), 60).goal == nil)
    precondition(p.balance == coins + 180)
    precondition(study(at(3, 23, 50), 40).goal == 30 && study(at(5, 23, 30), 35).goal == 30)
    p.mode = .rest
    p.begin(at: at(7), seconds: 3600)
    precondition(p.finish(at: at(7, 12), calendar: cal)!.goal == nil && p.goalDay(at: at(7, 12), calendar: cal)!.seconds == 0)

    // Years of study, and a damaged entry that never ends.
    p = Profile()
    p.setGoal(15, at: at(1), calendar: cal)
    var day = at(1)
    for _ in 0..<3000 {
        p.history.append(entry(day, 15))
        day = cal.date(byAdding: .day, value: 1, to: day)!
    }
    precondition(p.streak(at: day, calendar: cal) == Streak(current: 3000, best: 3000))
    p.history = [entry(at(1, 0), 1e12)]
    precondition(p.streak(at: at(10), calendar: cal) == Streak(current: 10, best: 10))
    precondition(p.goalDay(at: at(10), calendar: cal)!.fraction == 1)
    precondition(Goal.choices.map(goalText) == ["15m", "30m", "45m", "1h", "1h 30m", "2h", "3h", "4h"])
}

@main struct StudyTests {
    static func main() throws {
        BackupTests.run()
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
        p.begin(at: now)
        precondition(p.minutes == 5)
        precondition(p.finish(at: now + 300)?.coins == 0 && p.history.count == 1)
        p.mode = .focus
        p.selected = p.subjects[1].id
        p.begin(at: now)
        precondition(p.coinsSoFar(p.current!, at: now + 60) == 2)
        precondition(p.finish(at: now + 60)?.coins == 2)
        for i in 0...1 {
            p.begin(at: now)
            precondition(p.finish(at: now + 15)?.coins == i)
        }
        precondition(p.balance == 127)
        precondition(p.buy(.nightstand) && !p.buy(.nightstand) && !p.buy(.kitten))
        p.place(.nightstand, at: Spot(x: 0.2, y: 0.8))
        p.place(.nightstand, at: Spot(x: 0.8, y: 0.8))
        p.place(.kitten, at: Spot(x: 0.5, y: 0.8))
        precondition(p.decor.filter { $0.item == .nightstand }.map(\.spot) == [Spot(x: 0.8, y: 0.8)] && p.placed(.kitten) == nil)
        p.minutes = 0
        precondition(p.minutes == 1)
        p.minutes = 241
        precondition(p.minutes == 240 && p.breakMinutes == 5)
        try checkSaves()
        try checkLook()
        try checkBackup()
        checkCorrections()
        checkForgottenSessions()
        checkReminders()
        checkGoals()
        try checkRounds()
        try checkExams()
        try checkShop()
        checkText()
        checkTextSize()
        try checkWorld()
        print("Passed study, break, rounds, exam countdown, next step note, daily goal, streak, older save, backup, corrected and added session, reminder, relaunched timer, reward, purchase, placement, seating, town walk, seasonal set, streak gift, tag, day, week, month, colour and automatic backup checks.")
    }
}
