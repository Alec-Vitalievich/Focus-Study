import Foundation

enum Place: String, Codable, CaseIterable, Identifiable {
    case bedroom = "Bedroom", cafe = "Cafe", library = "Library", hall = "Hall", tea = "Tea"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .bedroom: return "My Room"
        case .cafe: return "Parisian Café"
        case .library: return "Town Library"
        case .hall: return "Lecture Hall"
        case .tea: return "Japanese Tea Room"
        }
    }
}

enum Item: String, Codable, CaseIterable, Identifiable {
    case books, mug, lamp, bunny, sakura, fish, shelf, kitten, flowers
    case nightstand, seat, cabinet, bookcase
    case peach, mint, blue, kimono, sailor, indigo, honey, berry
    // Added in 1.6.0.
    case globe, moon, strawberry, night, cloud, ears, headphones, stars
    case tulips, blossomTree, cardigan, crown
    case melon, surfboard, stripes, straw
    case pumpkins, toadstool, maple, beret
    case snowglobe, twinkle, snowflake, earmuffs
    case goldStar, trophy, moonrobe
    // Added in 2.0.0.
    case lowTable, tatamiBed, kotatsu, wallShelf, makeupTable, chest, floorCushion, rug, foldingScreen, paperLamp
    case onigiri, matcha, dango, taiyaki, berryMilk, ramen, nap
    // Added in 2.1.0.
    case sofa, canopyBed, beanbag, desk, piano, armoire, clothesRack, catTower, fireplace, monstera, standMirror, barre
    case wallArt, wallClock, lanterns
    case rugCheck, rugCloud, rugBerry, rugBear, rugTatami, rugHeart
    case teaSet, musicBox, cakeStand, pencilPot

    var id: String { rawValue }
    enum Kind: String, CaseIterable { case desktop = "Desk", furniture = "Furniture", outfit = "Clothes", extra = "Extras", treat = "Treats" }
    var kind: Kind {
        switch self {
        case .books, .mug, .lamp, .bunny, .sakura, .fish, .shelf, .kitten, .flowers,
             .globe, .moon, .tulips, .melon, .pumpkins, .snowglobe, .trophy,
             .teaSet, .musicBox, .cakeStand, .pencilPot: return .desktop
        case .nightstand, .seat, .cabinet, .bookcase, .blossomTree, .surfboard, .toadstool, .twinkle,
             .lowTable, .tatamiBed, .kotatsu, .wallShelf, .makeupTable, .chest, .floorCushion, .rug, .foldingScreen, .paperLamp,
             .sofa, .canopyBed, .beanbag, .desk, .piano, .armoire, .clothesRack, .catTower, .fireplace, .monstera, .standMirror, .barre,
             .wallArt, .wallClock, .lanterns, .rugCheck, .rugCloud, .rugBerry, .rugBear, .rugTatami, .rugHeart: return .furniture
        case .onigiri, .matcha, .dango, .taiyaki, .berryMilk, .ramen, .nap: return .treat
        case .ears, .headphones, .stars, .crown, .straw, .beret, .earmuffs, .goldStar: return .extra
        default: return .outfit
        }
    }
    var details: (name: String, price: Int) {
        switch self {
        case .books: return ("Pastel books", 0)
        case .mug: return ("Cat mug", 0)
        case .lamp: return ("Matcha lamp", 50)
        case .bunny: return ("Mochi bunny", 65)
        case .sakura: return ("Sakura bonsai", 80)
        case .fish: return ("Goldfish bowl", 70)
        case .shelf: return ("Little library", 90)
        case .kitten: return ("Napping kitty", 100)
        case .flowers: return ("Sunflowers", 40)
        case .nightstand: return ("Mushroom lamp", 75)
        case .seat: return ("Mint armchair", 100)
        case .cabinet: return ("Bonsai cabinet", 120)
        case .bookcase: return ("Cottage shelf", 140)
        case .peach: return ("Peach knit", 0)
        case .mint: return ("Mint hoodie", 0)
        case .blue: return ("Sky sweater", 0)
        case .kimono: return ("Sakura kimono", 80)
        case .sailor: return ("Sailor top", 60)
        case .indigo: return ("Indigo yukata", 120)
        case .honey: return ("Honey hoodie", 75)
        case .berry: return ("Berry knit", 55)
        case .globe: return ("Little globe", 160)
        case .moon: return ("Moon lamp", 220)
        case .strawberry: return ("Strawberry knit", 150)
        case .night: return ("Starry hoodie", 200)
        case .cloud: return ("Cloud pyjamas", 180)
        case .ears: return ("Cat ears", 140)
        case .headphones: return ("Headphones", 240)
        case .stars: return ("Star clips", 90)
        case .tulips: return ("Tulip pot", 160)
        case .blossomTree: return ("Blossom tree", 280)
        case .cardigan: return ("Petal cardigan", 200)
        case .crown: return ("Flower crown", 160)
        case .melon: return ("Watermelon", 160)
        case .surfboard: return ("Surfboard", 280)
        case .stripes: return ("Seaside stripes", 200)
        case .straw: return ("Straw hat", 160)
        case .pumpkins: return ("Little pumpkins", 160)
        case .toadstool: return ("Toadstool house", 280)
        case .maple: return ("Maple cardigan", 200)
        case .beret: return ("Berry beret", 160)
        case .snowglobe: return ("Snow globe", 160)
        case .twinkle: return ("Twinkle tree", 280)
        case .snowflake: return ("Snowflake jumper", 200)
        case .earmuffs: return ("Fluffy earmuffs", 160)
        case .goldStar: return ("Golden star", 0)
        case .trophy: return ("Study trophy", 0)
        case .moonrobe: return ("Moonlight robe", 0)
        case .lowTable: return ("Low study table", 0)
        case .tatamiBed: return ("Tatami bed", 160)
        case .kotatsu: return ("Kotatsu", 180)
        case .wallShelf: return ("Wall shelf", 90)
        case .makeupTable: return ("Make-up table", 170)
        case .chest: return ("Tansu chest", 150)
        case .floorCushion: return ("Floor cushion", 40)
        case .rug: return ("Round rug", 70)
        case .foldingScreen: return ("Folding screen", 130)
        case .paperLamp: return ("Paper floor lamp", 80)
        case .onigiri: return ("Onigiri", 50)
        case .matcha: return ("Matcha", 40)
        case .dango: return ("Dango", 60)
        case .taiyaki: return ("Taiyaki", 70)
        case .berryMilk: return ("Strawberry milk", 60)
        case .ramen: return ("Ramen", 100)
        case .nap: return ("Little nap", 80)
        case .sofa: return ("Button sofa", 190)
        case .canopyBed: return ("Canopy bed", 320)
        case .beanbag: return ("Smiley beanbag", 90)
        case .desk: return ("Writing desk", 150)
        case .piano: return ("Upright piano", 300)
        case .armoire: return ("Painted wardrobe", 200)
        case .clothesRack: return ("Clothes rack", 160)
        case .catTower: return ("Cat tower", 180)
        case .fireplace: return ("Fireplace", 260)
        case .monstera: return ("Leafy monstera", 90)
        case .standMirror: return ("Tall mirror", 110)
        case .barre: return ("Ballet barre", 140)
        case .wallArt: return ("Little painting", 80)
        case .wallClock: return ("Cuckoo clock", 100)
        case .lanterns: return ("Paper lanterns", 90)
        case .rugCheck: return ("Checked rug", 90)
        case .rugCloud: return ("Cloud rug", 100)
        case .rugBerry: return ("Strawberry rug", 110)
        case .rugBear: return ("Bear rug", 110)
        case .rugTatami: return ("Tatami mat", 90)
        case .rugHeart: return ("Lacy heart rug", 110)
        case .teaSet: return ("Matcha tea set", 90)
        case .musicBox: return ("Ballerina music box", 140)
        case .cakeStand: return ("Cake stand", 90)
        case .pencilPot: return ("Pencil pot", 40)
        }
    }
    /// Streak gifts can’t be bought.
    var gift: StreakGift? { StreakGift.all.first { $0.item == self } }
    /// Everyone has these from the start.
    var free: Bool { details.price == 0 && gift == nil }
    var season: Season? { Season.allCases.first { $0.items.contains(self) } }
    /// A set is a quarter off during its own season.
    func price(in season: Season?) -> Int {
        let full = details.price
        return season != nil && season == self.season ? full * 3 / 4 : full
    }
}

/// Four sets that stay in the shop all year. Owning a whole set adds something new to the air.
enum Season: String, CaseIterable, Identifiable {
    case spring = "Spring", summer = "Summer", autumn = "Autumn", winter = "Winter"
    var id: String { rawValue }
    var items: [Item] {
        switch self {
        case .spring: return [.tulips, .blossomTree, .cardigan, .crown]
        case .summer: return [.melon, .surfboard, .stripes, .straw]
        case .autumn: return [.pumpkins, .toadstool, .maple, .beret]
        case .winter: return [.snowglobe, .twinkle, .snowflake, .earmuffs]
        }
    }
    var drift: Drift {
        switch self {
        case .spring: return .butterflies
        case .summer: return .fireflies
        case .autumn: return .leaves
        case .winter: return .snow
        }
    }
    /// Places with most of their land south of the equator, where December is summer.
    static let southern: Set<String> = ["AR", "AU", "BO", "BR", "BW", "CL", "FJ", "LS", "MG", "MU", "MZ", "NA", "NC", "NZ",
                                        "PE", "PG", "PY", "SZ", "TO", "UY", "VU", "WS", "ZA", "ZM", "ZW"]
    static func at(_ date: Date, region: String?, calendar: Calendar = .current) -> Season {
        // Seasons change on the first of March, June, September and December.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let quarter = gregorian.component(.month, from: date) % 12 / 3
        let north: [Season] = [.winter, .spring, .summer, .autumn]
        return north[(quarter + (region.map(southern.contains) == true ? 2 : 0)) % 4]
    }
    static var now: Season { at(.now, region: Locale.current.region?.identifier) }
}

/// What floats through the room.
enum Drift: String, Codable, CaseIterable {
    case petals = "Petals", butterflies = "Butterflies", fireflies = "Fireflies", leaves = "Leaves", snow = "Snow"
}

/// A present for keeping up the daily goal. The best streak counts, so a break never takes one away.
struct StreakGift: Equatable {
    let days: Int
    var coins = 0
    var item: Item?
    var name: String { item?.details.name ?? coinText(coins) }
    static let all = [StreakGift(days: 3, coins: 60), StreakGift(days: 7, item: .goldStar), StreakGift(days: 14, coins: 150),
                      StreakGift(days: 30, item: .trophy), StreakGift(days: 60, coins: 400), StreakGift(days: 100, item: .moonrobe)]
}

/// The four places furniture could go before 2.0.0. Only old saves use them.
enum Slot: String, Codable, CaseIterable, Identifiable {
    case left = "Desk left", right = "Desk right", floor = "Floor left", corner = "Floor right"
    var id: String { rawValue }
}

/// What My Room’s floor is made of. Each is free, and comes in every colour.
enum Floor: String, Codable, CaseIterable, Identifiable {
    case boards, herringbone, tatami, checks, flowers, carpet, meadow
    var id: String { rawValue }
    var picture: String { "floor-" + rawValue }
    var title: String {
        switch self {
        case .boards: return "Floorboards"
        case .herringbone: return "Herringbone"
        case .tatami: return "Tatami"
        case .checks: return "Checked tiles"
        case .flowers: return "Flower tiles"
        case .carpet: return "Heart carpet"
        case .meadow: return "Daisy meadow"
        }
    }
}

struct Subject: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var color: UInt32
    var archived = false
    /// Where to start next time.
    var note: String?
    static let palette: [UInt32] = [0xA28CE2, 0xEF8394, 0x72B89E, 0x77ADEC, 0xF2AC5D, 0xD389C9, 0x96B75C, 0x43A9BC]
}

enum Mode: String, Codable, CaseIterable { case focus = "Focus", rest = "Break" }

struct WorkSpan: Codable, Equatable {
    var start: Date
    var duration: TimeInterval
    var end: Date { start.addingTimeInterval(duration) }
    func overlap(_ interval: DateInterval) -> TimeInterval {
        max(0, min(end, interval.end).timeIntervalSince(max(start, interval.start)))
    }
}

/// Active time is a list of real intervals. Pauses never count, including across relaunches.
struct Run: Codable, Identifiable {
    var id = UUID()
    let mode: Mode
    let subject: UUID
    let duration: TimeInterval
    /// Set when sessions follow each other.
    var rounds: Rounds?
    var spans: [WorkSpan] = []
    var started: Date?
    var earnedTime: TimeInterval { spans.reduce(0) { $0 + $1.duration } }
    var deadline: Date? { started?.addingTimeInterval(duration - earnedTime) }
    func remaining(_ now: Date) -> TimeInterval {
        let maximum = max(0, duration - earnedTime)
        guard let deadline else { return maximum }
        return min(maximum, max(0, deadline.timeIntervalSince(now)))
    }
    mutating func pause(_ now: Date) {
        guard let started else { return }
        let seconds = max(0, min(duration - earnedTime, now.timeIntervalSince(started)))
        if seconds > 0 { spans.append(WorkSpan(start: started, duration: seconds)) }
        self.started = nil
    }
}

/// Focus sessions that follow each other, with a break after each one but the last.
struct Rounds: Codable, Equatable {
    static let most = 6
    /// The focus session that is running, or that the running break comes after. The first is 1.
    var number = 1
    let count: Int
    let focus: TimeInterval
    let rest: TimeInterval
    // What the earlier rounds brought in, for the page at the end.
    var coins = 0
    var studied: TimeInterval = 0
    var goal: Int?
}

/// An exam or something to hand in.
struct Exam: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    /// Midday, which keeps it on the same date after most time zone changes.
    var day: Date
    /// The task that counts as studying for it.
    var subject: UUID?
    /// Zero is today. Days aren’t all 24 hours long, so this rounds.
    func daysLeft(at now: Date, calendar: Calendar = .current) -> Int {
        Int((calendar.startOfDay(for: day).timeIntervalSince(calendar.startOfDay(for: now)) / 86400).rounded())
    }
    static func midday(_ date: Date, calendar: Calendar = .current) -> Date {
        let day = calendar.wholeDay(date)
        return day.start.addingTimeInterval(day.duration / 2)
    }
}

struct Entry: Identifiable, Codable, Equatable {
    var id: UUID
    var subject: UUID
    var spans: [WorkSpan]
    var coins: Int
    func total(_ range: DateInterval) -> TimeInterval { spans.reduce(0) { $0 + $1.overlap(range) } }
    var length: TimeInterval { spans.reduce(0) { $0 + $1.duration } }
    /// Takes the extra time off the end, where a forgotten timer keeps running.
    mutating func shorten(to seconds: TimeInterval) {
        var left = max(0, seconds)
        spans = spans.compactMap { span in
            let part = min(span.duration, left)
            left -= part
            return part > 0 ? WorkSpan(start: span.start, duration: part) : nil
        }
    }
}

struct Receipt: Identifiable {
    let id = UUID()
    let run: Run
    let coins: Int
    /// The daily goal in minutes, when this session is the one that met it.
    let goal: Int?
    /// Focus time, with the earlier rounds.
    let studied: TimeInterval
}

/// A daily goal and when it began. It counts for the whole of that day, and until the next change. Zero minutes is no goal.
struct Goal: Codable, Equatable {
    var from: Date
    var minutes: Int
    static let choices = [15, 30, 45, 60, 90, 120, 180, 240]
    static func isMet(_ seconds: Double, _ minutes: Int) -> Bool { minutes > 0 && seconds >= Double(minutes * 60) }
}

struct GoalDay: Equatable {
    let minutes: Int
    let seconds: Double
    let end: Date
    var met: Bool { Goal.isMet(seconds, minutes) }
    var fraction: Double { min(1, seconds / Double(minutes * 60)) }
    var text: String { "\(timeText(seconds)) of \(goalText(minutes))" }
}

struct Streak: Equatable {
    var current = 0
    var best = 0
}

struct Profile: Codable {
    var name = "Mika"
    var look = Look()
    var place = Place.bedroom
    var balance = 120
    var owned = Set(Item.allCases.filter(\.free))
    /// Everything standing in My Room.
    var decor = Profile.firstRoom
    /// The colour chosen for each piece of furniture, as a position in `Item.tints`.
    var paint: [String: Int] = [:]
    /// The colour of My Room’s walls, as a position in `Item.tints`.
    var wall = 0
    var floor = Floor.boards
    /// The colour of the floor, as a position in `Item.tints`.
    var floorColour = 0
    /// The furniture your buddy uses in My Room. Without a choice, it’s the one nearest the front.
    var roomSeat: Item?
    /// The seat you chose in each place, by the place’s name.
    var seats: [String: Int] = [:]
    /// What your buddy has during a break.
    var treat: Item?
    /// Focus sessions finished beside each person in town.
    var met: [String: Int] = [:]
    var subjects = [Subject(name: "Maths", color: Subject.palette[0]),
                    Subject(name: "Reading", color: Subject.palette[2]),
                    Subject(name: "Writing", color: Subject.palette[1])]
    var selected: UUID
    var mode = Mode.focus
    var focusMinutes = 25
    var breakMinutes = 5
    /// How many focus sessions follow each other.
    var rounds = 1
    var exams: [Exam] = []
    var alerts = false
    var alertsOffered = false
    var petals = true
    var music = false
    /// The tune that repeats, by its file’s name. Without one, they all play in turn.
    var tune: String?
    var history: [Entry] = []
    var current: Run?
    var savedSeconds = 0.0
    /// When to be reminded on days without study yet, in minutes after midnight.
    var reminder: Int?
    /// The weekdays to be reminded on, as Calendar counts them. Nil is every day.
    var reminderDays: [Int]?
    /// The background sound’s file name. It plays while a timer runs.
    var sound: String?
    /// Oldest first. Keeping each change means a new goal doesn’t rewrite earlier days.
    var goals: [Goal] = []
    var drift = Drift.petals
    /// The streak gifts already opened, by their number of days.
    var gifts: Set<Int> = []

    init() { selected = subjects[0].id }
    var subject: Subject { subjects.first { $0.id == selected } ?? subjects[0] }
    var minutes: Int {
        get { mode == .focus ? focusMinutes : breakMinutes }
        set {
            if mode == .focus { focusMinutes = min(240, max(1, newValue)) }
            else { breakMinutes = min(240, max(1, newValue)) }
        }
    }
    mutating func buy(_ item: Item, in season: Season? = nil) -> Bool {
        let price = item.price(in: season)
        guard !owned.contains(item), item.gift == nil, balance >= price else { return false }
        balance -= price
        owned.insert(item)
        return true
    }
    /// Rounds use the timer’s own times, so a session with its own length is always a single one.
    mutating func begin(at now: Date, seconds: Double? = nil) {
        guard current == nil else { return }
        let duration = seconds ?? Double(minutes * 60)
        guard duration > 0, duration <= 14400 else { return }
        current = Run(mode: mode, subject: selected, duration: duration, started: now)
        if mode == .focus && rounds > 1 && seconds == nil {
            current?.rounds = Rounds(count: rounds, focus: duration, rest: Double(breakMinutes * 60))
        }
    }
    func coinsSoFar(_ run: Run, at date: Date) -> Int {
        guard run.mode == .focus else { return 0 }
        let value = savedSeconds + run.duration - run.remaining(date)
        return Int((value + 0.000001) / 30)
    }
    /// What the page at the end will show, with the earlier rounds.
    func coinsWithRounds(_ run: Run, at date: Date) -> Int { (run.rounds?.coins ?? 0) + coinsSoFar(run, at: date) }
    mutating func finish(at now: Date, calendar: Calendar = .current) -> Receipt? {
        guard var run = current else { return nil }
        current = nil
        run.pause(now)
        var reward = 0
        var goal: Int?
        if run.mode == .focus, run.earnedTime > 0 {
            // One coin per 30 focused seconds. Carry fractions forward.
            reward = coinsSoFar(run, at: now)
            savedSeconds = max(0, savedSeconds + run.earnedTime - Double(reward * 30))
            balance += reward
            let entry = Entry(id: run.id, subject: run.subject, spans: run.spans, coins: reward)
            goal = goalMet(by: entry, calendar: calendar)
            history.append(entry)
            if run.earnedTime + 0.01 >= run.duration { for person in neighbours(at: now) { met[person.id, default: 0] += 1 } }
        }
        // Stopping the rounds during a break leaves the timer ready to focus.
        if run.rounds != nil { mode = .focus }
        return Receipt(run: run, coins: (run.rounds?.coins ?? 0) + reward, goal: goal ?? run.rounds?.goal,
                       studied: (run.rounds?.studied ?? 0) + (run.mode == .focus ? run.earnedTime : 0))
    }
    /// Ends whatever has run out by now and starts what follows it, each at the moment the last one ended.
    /// That way rounds carry on while the app is closed. Returns the receipt once nothing follows.
    mutating func advance(to now: Date, calendar: Calendar = .current) -> Receipt? {
        while let run = current, run.remaining(now) <= 0 {
            let receipt = turn(at: run.deadline ?? now, calendar: calendar)
            if current == nil { return receipt }
        }
        return nil
    }
    /// Cuts a break between two rounds short.
    mutating func skipBreak(at now: Date, calendar: Calendar = .current) {
        guard let run = current, run.mode == .rest, run.rounds != nil else { return }
        _ = turn(at: now, calendar: calendar)
    }
    private mutating func turn(at end: Date, calendar: Calendar) -> Receipt? {
        guard let receipt = finish(at: end, calendar: calendar) else { return nil }
        let run = receipt.run
        guard var next = run.rounds else { return receipt }
        (next.coins, next.studied, next.goal) = (receipt.coins, receipt.studied, receipt.goal)
        if run.mode == .focus {
            guard next.number < next.count else { return receipt }
            current = Run(mode: .rest, subject: run.subject, duration: next.rest, rounds: next, started: end)
        } else {
            next.number += 1
            current = Run(mode: .focus, subject: run.subject, duration: next.focus, rounds: next, started: end)
        }
        mode = current?.mode ?? .focus
        return receipt
    }
}

extension Run {
    /// What runs now and everything that follows it by itself. Empty while paused.
    var phases: [(mode: Mode, end: Date)] {
        guard var end = deadline else { return [] }
        var list = [(mode, end)]
        guard let rounds else { return list }
        var mode = mode, number = rounds.number
        while mode == .rest || number < rounds.count {
            if mode == .focus { (mode, end) = (.rest, end + rounds.rest) }
            else { (mode, end, number) = (.focus, end + rounds.focus, number + 1) }
            list.append((mode, end))
        }
        return list
    }
}

extension Profile {
    /// The first exam from today on.
    func nextExam(at now: Date, calendar: Calendar = .current) -> Exam? {
        exams.filter { $0.daysLeft(at: now, calendar: calendar) >= 0 }.min { $0.day < $1.day }
    }
    /// Focus time on an exam’s task in the last seven days, today included.
    func recentStudy(for exam: Exam, at now: Date, calendar: Calendar = .current) -> Double {
        guard let subject = exam.subject, let first = calendar.date(byAdding: .day, value: -6, to: now) else { return 0 }
        let week = DateInterval(start: calendar.startOfDay(for: first), end: calendar.dayAfter(now))
        return history.filter { $0.subject == subject }.time(in: week)
    }
    mutating func setNote(_ text: String, for subject: UUID) {
        guard let index = subjects.firstIndex(where: { $0.id == subject }) else { return }
        let note = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        subjects[index].note = note.isEmpty ? nil : note
    }

    /// The sessions with focus time in a period, latest first.
    func sessions(in period: DateInterval) -> [Entry] {
        history.filter { $0.total(period) > 0 }.sorted { ($0.spans.first?.start ?? .distantPast) > ($1.spans.first?.start ?? .distantPast) }
    }
    /// Corrects a session in the journal. Its coins stay, because they may be spent already.
    mutating func correct(_ id: UUID, subject: UUID, seconds: TimeInterval? = nil) {
        guard let index = history.firstIndex(where: { $0.id == id }), subjects.contains(where: { $0.id == subject }) else { return }
        history[index].subject = subject
        if let seconds, seconds > 0 { history[index].shorten(to: seconds) }
    }
    /// Why a session that wasn’t timed can’t have been then, or nil when it can.
    func objection(to span: WorkSpan, at now: Date) -> String? {
        if span.end > now { return "That would end in the future. Start earlier, or make it shorter." }
        let range = DateInterval(start: span.start, duration: span.duration)
        var taken = history.flatMap(\.spans)
        if let current { taken += current.spans + (current.started.map { [WorkSpan(start: $0, duration: max(0, now.timeIntervalSince($0)))] } ?? []) }
        return taken.contains { $0.overlap(range) > 0 } ? "You already have a session at that time." : nil
    }
    /// Study without the timer. It counts everywhere, but only the timer earns coins.
    mutating func addSession(_ span: WorkSpan, subject: UUID, at now: Date) {
        guard span.duration > 0, objection(to: span, at: now) == nil, subjects.contains(where: { $0.id == subject }) else { return }
        let entry = Entry(id: UUID(), subject: subject, spans: [span], coins: 0)
        history.insert(entry, at: history.firstIndex { ($0.spans.first?.start ?? .distantPast) > span.start } ?? history.count)
    }
    /// Adds or takes away a day to be reminded on. The last one stays.
    mutating func toggleReminder(on weekday: Int) {
        var days = Set(reminderDays ?? Array(1...7))
        if days.remove(weekday) == nil { days.insert(weekday) }
        guard !days.isEmpty else { return }
        reminderDays = days.count == 7 ? nil : days.sorted()
    }
    /// The reminders for the coming week. Today is left out once there has been some study.
    func reminders(at now: Date, calendar: Calendar = .current) -> [(date: Date, words: String)] {
        guard let reminder else { return [] }
        let studied = history.time(in: calendar.wholeDay(now)) > 0 || current?.mode == .focus
        // The same weekday next week counts too, for when today’s is over.
        return (0...7).compactMap { n in
            guard n > 0 || !studied, let day = calendar.date(byAdding: .day, value: n, to: now),
                  let date = calendar.date(bySettingHour: reminder / 60, minute: reminder % 60, second: 0, of: day), date > now,
                  reminderDays?.contains(calendar.component(.weekday, from: date)) ?? true else { return nil }
            if let exam = nextExam(at: date, calendar: calendar) {
                return (date, "\(exam.name) \(countdownText(exam.daysLeft(at: date, calendar: calendar))). A little today goes a long way.")
            }
            return (date, "\(name) has kept you a seat. Even a few minutes count.")
        }.prefix(7).map { $0 }
    }
    mutating func deleteSession(_ id: UUID) { history.removeAll { $0.id == id } }

    /// The goal chosen most recently, even if it starts tomorrow. Zero is off.
    var dailyGoal: Int { goals.last?.minutes ?? 0 }

    func goal(on day: Date, calendar: Calendar = .current) -> Int {
        let next = calendar.dayAfter(day)
        return goals.last { $0.from < next }?.minutes ?? 0
    }
    /// Today’s goal and finished focus time, or nil when the goal is off.
    func goalDay(at now: Date, calendar: Calendar = .current) -> GoalDay? {
        let minutes = goal(on: now, calendar: calendar)
        guard minutes > 0, dailyGoal > 0 else { return nil }
        let day = calendar.wholeDay(now)
        return GoalDay(minutes: minutes, seconds: history.time(in: day), end: day.end)
    }
    /// The new goal counts from today. If today’s goal is already met, a higher goal or none starts tomorrow, so today still counts.
    mutating func setGoal(_ minutes: Int, at now: Date, calendar: Calendar = .current) {
        let value = min(1440, max(0, minutes))
        var day = calendar.wholeDay(now)
        let today = goal(on: now, calendar: calendar)
        if Goal.isMet(history.time(in: day), today) && (value == 0 || value > today) {
            day = calendar.wholeDay(day.end)
        }
        goals.removeAll { $0.from >= day.start }
        // Midday keeps the change on the same date after most time zone changes.
        if dailyGoal != value { goals.append(Goal(from: day.start.addingTimeInterval(day.duration / 2), minutes: value)) }
    }
    func streak(at now: Date, calendar: Calendar = .current) -> Streak {
        var result = Streak()
        let today = calendar.startOfDay(for: now), tomorrow = calendar.dayAfter(now)
        guard let first = goals.first, first.from < tomorrow else { return result }
        let period = DateInterval(start: calendar.startOfDay(for: first.from), end: tomorrow)
        var run = 0
        var last: Date?
        for (day, seconds) in history.byDay(in: period, calendar: calendar).sorted(by: { $0.key < $1.key })
        where Goal.isMet(seconds, goal(on: day, calendar: calendar)) {
            if let last, calendar.dayAfter(last) == day { run += 1 } else { run = 1 }
            result.best = max(result.best, run)
            last = day
        }
        // Today isn’t over, so a streak that reached yesterday is still going.
        if let last, last == today || calendar.dayAfter(last) == today { result.current = run }
        return result
    }
    func waitingGifts(_ streak: Streak) -> [StreakGift] {
        StreakGift.all.filter { $0.days <= streak.best && !gifts.contains($0.days) }
    }
    mutating func open(_ gift: StreakGift, streak: Streak) -> Bool {
        guard waitingGifts(streak).contains(gift) else { return false }
        gifts.insert(gift.days)
        balance += gift.coins
        if let item = gift.item { owned.insert(item) }
        return true
    }
    func hasSet(_ season: Season) -> Bool { owned.isSuperset(of: season.items) }
    /// Petals are free. The others come with a finished set.
    var drifts: [Drift] { [.petals] + Season.allCases.filter(hasSet).map(\.drift) }
    /// Call before the entry joins the history.
    private func goalMet(by entry: Entry, calendar: Calendar) -> Int? {
        guard !goals.isEmpty, let first = entry.spans.map(\.start).min(), let last = entry.spans.map(\.end).max() else { return nil }
        for day in [entry].byDay(in: DateInterval(start: first, end: last), calendar: calendar).keys.sorted(by: >) {
            let minutes = goal(on: day, calendar: calendar)
            let range = calendar.wholeDay(day)
            if !Goal.isMet(history.time(in: range), minutes), Goal.isMet((history + [entry]).time(in: range), minutes) { return minutes }
        }
        return nil
    }
}

extension Calendar {
    /// Some days start at 1:00 when the clocks change, so this always looks up the real start.
    func dayAfter(_ date: Date) -> Date {
        let start = startOfDay(for: date)
        return startOfDay(for: self.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(90000))
    }
    func wholeDay(_ date: Date) -> DateInterval { DateInterval(start: startOfDay(for: date), end: dayAfter(date)) }
}

extension Array where Element == Entry {
    // Adding up dates leaves tiny errors, so totals are rounded to the millisecond.
    func time(in range: DateInterval) -> Double {
        (reduce(0) { $0 + $1.total(range) } * 1000).rounded() / 1000
    }
    /// Focus time for each local day, keyed by the start of the day.
    func byDay(in period: DateInterval, calendar: Calendar) -> [Date: Double] {
        var days = [Date: Double]()
        for entry in self {
            for span in entry.spans where span.overlap(period) > 0 {
                var cursor = calendar.startOfDay(for: Swift.max(period.start, span.start))
                let end = Swift.min(span.end, period.end)
                while cursor < end {
                    let next = calendar.dayAfter(cursor)
                    guard next > cursor else { break }
                    let start = Swift.max(cursor, period.start)
                    days[cursor, default: 0] += span.overlap(DateInterval(start: start, end: Swift.max(start, Swift.min(next, period.end))))
                    cursor = next
                }
            }
        }
        return days.mapValues { ($0 * 1000).rounded() / 1000 }
    }
}

extension Profile {
    // Saves from older versions don’t have newer settings, so those fall back to their defaults.
    // Add every new property here. Make new properties in the nested types optional.
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        balance = try c.decode(Int.self, forKey: .balance)
        owned = try c.decode(Set<Item>.self, forKey: .owned)
        subjects = try c.decode([Subject].self, forKey: .subjects)
        selected = try c.decode(UUID.self, forKey: .selected)
        history = try c.decode([Entry].self, forKey: .history)
        current = try c.decodeIfPresent(Run.self, forKey: .current)
        try c.read(.name, into: &name)
        try c.read(.look, into: &look)
        try c.read(.place, into: &place)
        owned.formUnion(Item.allCases.filter(\.free))
        try c.read(.paint, into: &paint)
        try c.read(.wall, into: &wall)
        try c.read(.floor, into: &floor)
        try c.read(.floorColour, into: &floorColour)
        try c.read(.seats, into: &seats)
        try c.read(.treat, into: &treat)
        try c.read(.met, into: &met)
        if let room = try c.decodeIfPresent([Placed].self, forKey: .decor) {
            decor = room
            roomSeat = try c.decodeIfPresent(Item.self, forKey: .roomSeat)
        } else if let setup = try decoder.container(keyedBy: Before2.self).decodeIfPresent([Slot: Item].self, forKey: .setup) {
            decor = Profile.moved(setup)
        }
        try c.read(.mode, into: &mode)
        try c.read(.focusMinutes, into: &focusMinutes)
        try c.read(.breakMinutes, into: &breakMinutes)
        try c.read(.rounds, into: &rounds)
        try c.read(.exams, into: &exams)
        try c.read(.alerts, into: &alerts)
        try c.read(.alertsOffered, into: &alertsOffered)
        try c.read(.petals, into: &petals)
        try c.read(.music, into: &music)
        try c.read(.tune, into: &tune)
        try c.read(.savedSeconds, into: &savedSeconds)
        reminder = try c.decodeIfPresent(Int.self, forKey: .reminder)
        reminderDays = try c.decodeIfPresent([Int].self, forKey: .reminderDays)
        sound = try c.decodeIfPresent(String.self, forKey: .sound)
        try c.read(.goals, into: &goals)
        try c.read(.drift, into: &drift)
        try c.read(.gifts, into: &gifts)
    }
}

private enum Before2: String, CodingKey { case setup }

extension KeyedDecodingContainer {
    /// Leaves the default in place when an older save doesn’t have the key.
    func read<T: Decodable>(_ key: Key, into value: inout T) throws {
        if let saved = try decodeIfPresent(T.self, forKey: key) { value = saved }
    }
}

/// A copy of everything in the app, for moving to another device.
struct Backup: Codable {
    static let kind = "PetalStudy.backup"
    var format: String
    /// Version 2 can hold things that apps before 2.0.0 don’t know, and version 3 those from 2.1.0.
    var version: Int
    var profile: Profile

    /// A running timer belongs to the device it started on.
    init(format: String = Backup.kind, version: Int = 3, profile: Profile) {
        (self.format, self.version, self.profile) = (format, version, profile)
        self.profile.current = nil
    }

    enum Problem: LocalizedError {
        case notABackup, newer, damaged
        var errorDescription: String? {
            switch self {
            case .notABackup: return "This isn’t a Benkyo Buddy backup."
            case .newer: return "This backup was made by a newer version. Update Benkyo Buddy before restoring it."
            case .damaged: return "This backup is damaged and can’t be restored."
            }
        }
    }
    static func read(_ bytes: Data) throws -> Profile {
        struct Header: Decodable { var format: String; var version: Int }
        guard let header = try? JSONDecoder().decode(Header.self, from: bytes), header.format == kind else { throw Problem.notABackup }
        guard (1...3).contains(header.version) else { throw Problem.newer }
        guard var p = try? JSONDecoder().decode(Backup.self, from: bytes).profile, p.usable else { throw Problem.damaged }
        // Older backups can have a running timer in them.
        p.current = nil
        return p
    }
}

extension Profile {
    var usable: Bool {
        subjects.contains { $0.id == selected } && Set(subjects.map(\.id)).count == subjects.count &&
        Set(history.map(\.id)).count == history.count && history.allSatisfy { $0.coins >= 0 && $0.spans.allSatisfy { $0.duration >= 0 } } &&
        balance >= 0 && savedSeconds >= 0 && (1...240).contains(focusMinutes) && (1...240).contains(breakMinutes) &&
        (1...Rounds.most).contains(rounds) && (reminder.map { (0..<1440).contains($0) } ?? true) && (reminderDays.map { !$0.isEmpty && $0.allSatisfy((1...7).contains) } ?? true) && Set(exams.map(\.id)).count == exams.count &&
        decor.allSatisfy { owned.contains($0.item) && [.desktop, .furniture].contains($0.item.kind) && $0.spot.x.isFinite && $0.spot.y.isFinite } &&
        Set(decor.map(\.item)).count == decor.count && decor.allSatisfy { thing in
            thing.on == nil || decor.contains { $0.item == thing.on && $0.on == nil && $0.item.top != nil }
        } &&
        goals.allSatisfy { (0...1440).contains($0.minutes) } && zip(goals, goals.dropFirst()).allSatisfy { $0.from < $1.from }
    }
}

struct Report {
    let period: DateInterval
    var days: [(date: Date, time: Double)] = []
    var totals: [UUID: Double] = [:]
    var sessions = 0
    var total: Double { totals.values.reduce(0, +) }

    init(_ history: [Entry], around date: Date, month: Bool, calendar: Calendar = .current) {
        period = calendar.dateInterval(of: month ? .month : .weekOfYear, for: date)!
        var day = period.start
        let byDay = history.byDay(in: period, calendar: calendar)
        for entry in history {
            let seconds = entry.total(period)
            guard seconds > 0 else { continue }
            sessions += 1
            totals[entry.subject, default: 0] += seconds
        }
        while day < period.end {
            days.append((day, byDay[day, default: 0]))
            let next = calendar.dayAfter(day)
            guard next > day else { break }
            day = next
        }
    }
}

func timeText(_ seconds: Double) -> String {
    let value = max(0, Int(seconds + 0.000001))
    if value > 0 && value < 60 { return "\(value)s" }
    if value < 3600 { return "\(value / 60)m" }
    return "\(value / 3600)h \(value % 3600 / 60)m"
}

func goalText(_ minutes: Int) -> String {
    minutes >= 60 && minutes % 60 == 0 ? "\(minutes / 60)h" : timeText(Double(minutes * 60))
}

func countdownText(_ days: Int) -> String {
    switch days {
    case ..<0: return days == -1 ? "yesterday" : "\(-days) days ago"
    case 0: return "today"
    case 1: return "tomorrow"
    default: return "in \(days) days"
    }
}

func coinText(_ count: Int) -> String { count == 1 ? "1 coin" : "\(count) coins" }

func clockText(_ seconds: Double) -> String {
    let value = max(0, Int(ceil(seconds)))
    return String(format: "%02d:%02d", value / 60, value % 60)
}
