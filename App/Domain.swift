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

struct Look: Codable, Equatable {
    var skin = 1, face = 0, eyes = 0, hair = 0, color = 1, accessory = 1
    var outfit: Item = .peach
}

enum Item: String, Codable, CaseIterable, Identifiable {
    case books, mug, lamp, bunny, sakura, fish, shelf, kitten, flowers
    case nightstand, seat, cabinet, bookcase
    case peach, mint, blue, kimono, sailor, indigo, honey, berry

    var id: String { rawValue }
    enum Kind: String, CaseIterable { case desktop = "Desk", furniture = "Furniture", outfit = "Clothes" }
    var kind: Kind {
        switch self {
        case .books, .mug, .lamp, .bunny, .sakura, .fish, .shelf, .kitten, .flowers: return .desktop
        case .nightstand, .seat, .cabinet, .bookcase: return .furniture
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
        }
    }
}

enum Slot: String, Codable, CaseIterable, Identifiable {
    case left = "Desk left", right = "Desk right", floor = "Floor left", corner = "Floor right"
    var id: String { rawValue }
    var kind: Item.Kind { self == .left || self == .right ? .desktop : .furniture }
}

struct Subject: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var color: UInt32
    var archived = false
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
    var protected: Bool
    var companion: String?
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

struct Entry: Identifiable, Codable {
    var id: UUID
    var subject: UUID
    var spans: [WorkSpan]
    var coins: Int
    func total(_ range: DateInterval) -> TimeInterval { spans.reduce(0) { $0 + $1.overlap(range) } }
}

struct Receipt: Identifiable {
    let id = UUID()
    let run: Run
    let coins: Int
}

struct Profile: Codable {
    var name = "Mika"
    var look = Look()
    var place = Place.bedroom
    var balance = 120
    var owned = Set(Item.allCases.filter { $0.details.price == 0 })
    var setup: [Slot: Item] = [.left: .books, .right: .mug]
    var subjects = [Subject(name: "Math", color: Subject.palette[0]),
                    Subject(name: "Reading", color: Subject.palette[2]),
                    Subject(name: "Writing", color: Subject.palette[1])]
    var selected: UUID
    var mode = Mode.focus
    var focusMinutes = 25
    var breakMinutes = 5
    var blocking = false
    var alerts = false
    var alertsOffered = false
    var petals = true
    var music = false
    var history: [Entry] = []
    var current: Run?
    var savedSeconds = 0.0
    var sharing = false

    init() { selected = subjects[0].id }
    var subject: Subject { subjects.first { $0.id == selected } ?? subjects[0] }
    var minutes: Int {
        get { mode == .focus ? focusMinutes : breakMinutes }
        set {
            if mode == .focus { focusMinutes = min(240, max(1, newValue)) }
            else { breakMinutes = min(240, max(1, newValue)) }
        }
    }
    mutating func buy(_ item: Item) -> Bool {
        guard !owned.contains(item), balance >= item.details.price else { return false }
        balance -= item.details.price
        owned.insert(item)
        return true
    }
    mutating func put(_ item: Item?, in slot: Slot) {
        if let item {
            guard item.kind == slot.kind, owned.contains(item) else { return }
            setup = setup.filter { $0.value != item }
        }
        setup[slot] = item
    }
    mutating func begin(at now: Date, seconds: Double? = nil, companion: String? = nil) {
        guard current == nil else { return }
        let duration = seconds ?? Double(minutes * 60)
        guard duration > 0, duration <= 14400 else { return }
        current = Run(mode: mode, subject: selected, duration: duration, protected: mode == .focus && blocking,
                      companion: companion, started: now)
    }
    private func credit(for run: Run, elapsed: Double) -> Double {
        savedSeconds + elapsed * (run.protected ? 1.5 : 1)
    }
    func coinsSoFar(_ run: Run, at date: Date) -> Int {
        guard run.mode == .focus else { return 0 }
        let value = credit(for: run, elapsed: run.duration - run.remaining(date))
        return Int((value + 0.000001) / 30)
    }
    mutating func finish(at now: Date) -> Receipt? {
        guard var run = current else { return nil }
        current = nil
        run.pause(now)
        var reward = 0
        if run.mode == .focus, run.earnedTime > 0 {
            // One coin per 30 focused seconds, or per 20 shielded seconds. Carry fractions forward.
            reward = coinsSoFar(run, at: now)
            savedSeconds = max(0, credit(for: run, elapsed: run.earnedTime) - Double(reward * 30))
            balance += reward
            history.append(Entry(id: run.id, subject: run.subject, spans: run.spans, coins: reward))
        }
        return Receipt(run: run, coins: reward)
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
        try c.read(.setup, into: &setup)
        try c.read(.mode, into: &mode)
        try c.read(.focusMinutes, into: &focusMinutes)
        try c.read(.breakMinutes, into: &breakMinutes)
        try c.read(.blocking, into: &blocking)
        try c.read(.alerts, into: &alerts)
        try c.read(.alertsOffered, into: &alertsOffered)
        try c.read(.petals, into: &petals)
        try c.read(.music, into: &music)
        try c.read(.savedSeconds, into: &savedSeconds)
        try c.read(.sharing, into: &sharing)
    }
}

extension KeyedDecodingContainer {
    /// Leaves the default in place when an older save doesn’t have the key.
    func read<T: Decodable>(_ key: Key, into value: inout T) throws {
        if let saved = try decodeIfPresent(T.self, forKey: key) { value = saved }
    }
}

/// A copy of everything in the app, for moving to another device.
struct Backup: Codable {
    static let kind = "PetalStudy.backup"
    var format = Backup.kind
    var version = 1
    var profile: Profile

    enum Problem: LocalizedError {
        case notABackup, newer, damaged
        var errorDescription: String? {
            switch self {
            case .notABackup: return "This isn’t a Petal Study backup."
            case .newer: return "This backup was made by a newer version. Update Petal Study before restoring it."
            case .damaged: return "This backup is damaged and can’t be restored."
            }
        }
    }
    static func read(_ bytes: Data) throws -> Profile {
        struct Header: Decodable { var format: String; var version: Int }
        guard let header = try? JSONDecoder().decode(Header.self, from: bytes), header.format == kind else { throw Problem.notABackup }
        guard header.version == 1 else { throw Problem.newer }
        guard var p = try? JSONDecoder().decode(Backup.self, from: bytes).profile, p.usable else { throw Problem.damaged }
        // A running timer, app blocking and iCloud sharing belong to the old device.
        p.current = nil
        p.blocking = false
        p.sharing = false
        return p
    }
}

extension Profile {
    var usable: Bool {
        subjects.contains { $0.id == selected } && Set(subjects.map(\.id)).count == subjects.count &&
        Set(history.map(\.id)).count == history.count && history.allSatisfy { $0.coins >= 0 && $0.spans.allSatisfy { $0.duration >= 0 } } &&
        balance >= 0 && savedSeconds >= 0 && (1...240).contains(focusMinutes) && (1...240).contains(breakMinutes) &&
        setup.allSatisfy { $0.value.kind == $0.key.kind && owned.contains($0.value) }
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
        var byDay = [Date: Double]()
        for entry in history {
            let seconds = entry.total(period)
            guard seconds > 0 else { continue }
            sessions += 1
            totals[entry.subject, default: 0] += seconds
            for span in entry.spans where span.overlap(period) > 0 {
                var cursor = max(period.start, calendar.startOfDay(for: span.start))
                while cursor < min(span.end, period.end) {
                    guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
                    byDay[cursor, default: 0] += span.overlap(DateInterval(start: cursor, end: next))
                    cursor = next
                }
            }
        }
        while day < period.end {
            days.append((day, byDay[day, default: 0]))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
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

func clockText(_ seconds: Double) -> String {
    let value = max(0, Int(ceil(seconds)))
    return String(format: "%02d:%02d", value / 60, value % 60)
}
