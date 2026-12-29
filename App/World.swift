import Foundation

/// A point in a room or on the town map. A room is 1 wide and 1 tall. The map is 1 wide and `TownMap.height` tall.
struct Spot: Codable, Equatable {
    var x, y: Double
    func distance(to other: Spot) -> Double { ((x - other.x) * (x - other.x) + (y - other.y) * (y - other.y)).squareRoot() }
    func toward(_ other: Spot, _ t: Double) -> Spot { Spot(x: x + (other.x - x) * t, y: y + (other.y - y) * t) }
}

/// The same steps on every launch and device, unlike Swift’s own hashing.
struct Dice {
    private var state: UInt64 = 0xCBF29CE484222325
    init(_ seed: String) { for byte in seed.utf8 { state = (state ^ UInt64(byte)) &* 0x100000001B3 } }
    mutating func roll(_ sides: Int) -> Int {
        state = state &+ 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return Int((z ^ (z >> 31)) % UInt64(max(1, sides)))
    }
}

/// Things further back are painted smaller. The floor starts at about 0.6.
func depth(_ y: Double) -> Double { min(1.1, max(0.4, 0.5 + (y - 0.69) * 1.63)) }

// MARK: Seats

/// A table in a public room. `x` is its middle and `y` where its feet stand.
struct StudyTable: Equatable {
    let x, y, width: Double
    /// Seat positions across the table, from -0.5 at its left end to 0.5 at its right end.
    let chairs: [Double]
}

struct Seat: Identifiable, Equatable {
    /// Counted through the room’s tables, so a saved seat keeps its number.
    let id: Int
    let table: Int
    let x, y: Double
}

extension Place {
    /// My Room has the furniture you place instead.
    var tables: [StudyTable] {
        let pair = [-0.24, 0.24]
        switch self {
        case .bedroom: return []
        case .tea: return [.init(x: 0.24, y: 0.69, width: 0.23, chairs: pair), .init(x: 0.76, y: 0.69, width: 0.23, chairs: pair),
                           .init(x: 0.27, y: 1.06, width: 0.42, chairs: pair), .init(x: 0.76, y: 1.06, width: 0.42, chairs: pair)]
        case .cafe: return [.init(x: 0.17, y: 0.70, width: 0.21, chairs: pair), .init(x: 0.50, y: 0.70, width: 0.21, chairs: pair), .init(x: 0.83, y: 0.70, width: 0.21, chairs: pair),
                            .init(x: 0.27, y: 1.05, width: 0.38, chairs: pair), .init(x: 0.75, y: 1.05, width: 0.38, chairs: pair)]
        case .library: return [.init(x: 0.25, y: 0.70, width: 0.36, chairs: [-0.32, 0, 0.32]), .init(x: 0.75, y: 0.70, width: 0.36, chairs: [-0.32, 0, 0.32]),
                               .init(x: 0.50, y: 1.06, width: 0.72, chairs: [-0.34, 0, 0.34])]
        case .hall: return [.init(x: 0.25, y: 0.68, width: 0.38, chairs: [-0.32, 0, 0.32]), .init(x: 0.75, y: 0.68, width: 0.38, chairs: [-0.32, 0, 0.32]),
                            .init(x: 0.25, y: 1.05, width: 0.46, chairs: pair), .init(x: 0.76, y: 1.05, width: 0.46, chairs: pair)]
        }
    }
    var seats: [Seat] {
        var all = [Seat]()
        for (number, table) in tables.enumerated() {
            for chair in table.chairs { all.append(Seat(id: all.count, table: number, x: table.x + chair * table.width, y: table.y)) }
        }
        return all
    }
    /// How high the table’s far edge is painted, in its own widths above its feet.
    var tableTop: Double {
        switch self {
        case .tea, .bedroom: return 0.35
        case .cafe: return 0.36
        case .library: return 0.21
        case .hall: return 0.24
        }
    }
    func sitting(at seat: Seat) -> Sitting {
        let table = tables[seat.table]
        let gap = table.chairs.count > 1 ? (table.chairs[1] - table.chairs[0]) * table.width : 0.21
        return Sitting(x: seat.x, y: table.y - tableTop * table.width * 1.5, width: min(gap, 0.21) * 1.06, upon: false)
    }
    /// The first seat on a first visit, at the front.
    var usualSeat: Int { max(0, seats.count - 2) }
}

/// Where a buddy is in a room, and how large.
struct Sitting: Equatable {
    var x: Double
    /// The table’s far edge, or the floor under the shoes of someone who sits on something.
    var y: Double
    var width: Double
    var upon: Bool
}

/// Something in a public room that answers when it’s tapped.
struct Sight: Identifiable, Equatable {
    enum Kind { case cat, sound, music, tip, plain }
    let id: String
    let name: String
    /// Without one, it’s part of the painted room.
    var picture: String?
    /// The middle of its base.
    let spot: Spot
    let width: Double
    /// Only for the painted ones, in room heights.
    var height = 0.0
    let kind: Kind
    let lines: [String]

    static let tips = ["Close the book and say it back in your own words.", "Do the hardest bit first, while you’re fresh.", "Teach it to someone. A cat counts.",
                       "Mix two topics instead of doing one for hours.", "Test yourself before you reread.", "Look at it again tomorrow. That’s when it sticks.",
                       "Stuck? Write down exactly what you don’t get.", "Finish by noting where to start next time."]
}

extension Place {
    var sights: [Sight] {
        switch self {
        case .bedroom: return []
        case .tea: return [
            Sight(id: "chime", name: "Wind chime", picture: "chime", spot: Spot(x: 0.62, y: 0.24), width: 0.036, kind: .sound, lines: ["Ting, ting…", "A little breeze."]),
            Sight(id: "kettle", name: "Kettle", picture: "kettle", spot: Spot(x: 0.515, y: 0.72), width: 0.075, kind: .sound, lines: ["Psssh… nearly ready.", "Fresh tea for everyone!"]),
            Sight(id: "cat", name: "Mochi the cat", picture: "cat-white", spot: Spot(x: 0.05, y: 0.72), width: 0.065, kind: .cat, lines: ["Purr…", "Five more minutes…", "Mrrp?"])]
        case .cafe: return [
            Sight(id: "cakes", name: "Cake window", spot: Spot(x: 0.70, y: 0.55), width: 0.15, height: 0.18, kind: .plain, lines: ["Fresh from the oven!", "The strawberry one is winking at you."]),
            Sight(id: "gramophone", name: "Gramophone", picture: "gramophone", spot: Spot(x: 0.335, y: 0.70), width: 0.075, kind: .music, lines: ["A little ballet to study by.", "Shh. Quiet time."]),
            Sight(id: "cat", name: "Pépin the cat", picture: "cat-grey", spot: Spot(x: 0.665, y: 0.70), width: 0.06, kind: .cat, lines: ["Miaou.", "Is that a croissant?", "Purr…"])]
        case .library: return [
            Sight(id: "shelf", name: "Bookshelf", spot: Spot(x: 0.12, y: 0.42), width: 0.2, height: 0.38, kind: .tip, lines: Sight.tips),
            Sight(id: "cat", name: "Inky the cat", picture: "cat-black", spot: Spot(x: 0.5, y: 0.485), width: 0.05, kind: .cat, lines: ["Purr…", "Inky has read them all.", "Mrow."]),
            Sight(id: "telescope", name: "Telescope", picture: "telescope", spot: Spot(x: 0.045, y: 0.70), width: 0.085, kind: .plain, lines: ["You can see the fountain from here!", "Three stars, one tiny moon."]),
            Sight(id: "lamp", name: "Reading lamp", picture: "floorlamp", spot: Spot(x: 0.957, y: 0.70), width: 0.07, kind: .sound, lines: ["Click!", "That’s cosier."])]
        case .hall: return [
            Sight(id: "board", name: "Chalkboard", spot: Spot(x: 0.5, y: 0.38), width: 0.54, height: 0.3, kind: .tip, lines: Sight.tips),
            Sight(id: "skeleton", name: "Professor Bones", picture: "skeleton", spot: Spot(x: 0.5, y: 0.69), width: 0.075, kind: .plain, lines: ["You’ve got the backbone for this.", "No body studies like you!", "Rattle rattle."])]
        }
    }
}

// MARK: People in town

/// Someone who lives in the app and studies around town.
struct Regular: Identifiable, Equatable {
    let id: String
    let name: String
    let look: Look
    let hello: String
    let working: String
    let resting: String

    static let all: [Regular] = [
        .init(id: "sol", name: "Sol", hello: "Shall we study?", working: "One page at a time.", resting: "Let’s stretch!") {
            $0.skin = 0xB5774B; $0.hair = .curls; $0.fringe = .curly; $0.color = 0x2E2629; $0.iris = 0x7A4A2A; $0.mouth = .grin; $0.outfit = .mint
        },
        .init(id: "yuki", name: "Yuki", hello: "Oh! Hello!", working: "Shh, nearly done.", resting: "Is it snack time?") {
            $0.skin = 0xFCE7D8; $0.hair = .halfup; $0.fringe = .full; $0.color = 0xB9C2CF; $0.eyes = .sleepy; $0.iris = 0x4A7FB5; $0.outfit = .snowflake
        },
        .init(id: "hana", name: "Hana", hello: "Lovely to see you.", working: "You’re doing well.", resting: "Tea tastes better together.") {
            $0.fringe = .swept; $0.color = 0x2E2629; $0.eyes = .lashes; $0.tie = .clips; $0.outfit = .kimono
        },
        .init(id: "theo", name: "Theo", hello: "This seat’s cosy.", working: "I love this chapter.", resting: "I read too fast again.") {
            $0.skin = 0xE5AE82; $0.hair = .crop; $0.fringe = .crop; $0.color = 0x784332; $0.eyes = .dot; $0.mouth = .smile; $0.glasses = true; $0.outfit = .stripes
        },
        .init(id: "amara", name: "Amara", hello: "Hi, study buddy!", working: "We’ve got this.", resting: "Tell me what you learnt!") {
            $0.skin = 0x5C3426; $0.hair = .ringlets; $0.fringe = .back; $0.color = 0x2E2629; $0.iris = 0x7A4A2A; $0.mouth = .grin; $0.freckles = false
            $0.tie = .headband; $0.tieColor = 0xE8B64C; $0.outfit = .berry
        },
        .init(id: "ren", name: "Ren", hello: "Good to see you.", working: "Slow and steady.", resting: "Look at that sky.") {
            $0.hair = .pony; $0.fringe = .airy; $0.color = 0xC4552F; $0.iris = 0x4F8A4B; $0.mouth = .open; $0.outfit = .indigo
        },
        .init(id: "odette", name: "Odette", hello: "Bonjour!", working: "Pliés after this page.", resting: "Up on your toes!") {
            $0.skin = 0xFCE7D8; $0.hair = .long; $0.color = 0xEBC77C; $0.eyes = .lashes; $0.iris = 0x4A7FB5; $0.mouth = .smile; $0.tie = .ribbons; $0.outfit = .peach
        },
        .init(id: "noor", name: "Noor", hello: "You came!", working: "Five more minutes.", resting: "Deep breath in.") {
            $0.skin = 0xCF9161; $0.hair = .braids; $0.fringe = .parted; $0.color = 0x39313C; $0.iris = 0x4F8A4B; $0.mouth = .smile; $0.tie = .ribbons; $0.tieColor = 0xC9414F
            $0.outfit = .cardigan
        },
        .init(id: "otis", name: "Otis", hello: "Room for one more!", working: "Quiet is nice.", resting: "That was a good one.") {
            $0.skin = 0x7A4630; $0.hair = .shaved; $0.color = 0x2E2629; $0.eyes = .dot; $0.mouth = .smile; $0.glasses = true; $0.freckles = false; $0.outfit = .honey
        },
        .init(id: "wren", name: "Wren", hello: "Hey there!", working: "Pencil’s flying!", resting: "Shall we get dango?") {
            $0.hair = .waves; $0.fringe = .swept; $0.color = 0xEE9CB0; $0.tips = 0xB79AD6; $0.iris = 0x7B57A8; $0.mouth = .cat; $0.outfit = .cloud
        }
    ]
    private init(id: String, name: String, hello: String, working: String, resting: String, dress: (inout Look) -> Void) {
        var look = Look()
        dress(&look)
        (self.id, self.name, self.look, self.hello, self.working, self.resting) = (id, name, look, hello, working, resting)
    }
    /// People move around every two hours. Your own seat is always yours.
    static func seated(in place: Place, at date: Date, mine: Int?) -> [Int: Regular] {
        // Everyone is in one place at a time.
        let (order, state) = shuffled(at: date)
        let people = order
        var dice = state
        let towns = Place.allCases.filter { $0 != .bedroom }
        var result = [Int: Regular]()
        for (n, person) in people.prefix(all.count - 2).enumerated() where towns[n % towns.count] == place {
            var free = place.seats.map(\.id).filter { result[$0] == nil }
            // Leave a free seat at each table.
            free.removeAll { id in
                let table = place.seats[id].table
                let taken = place.seats.filter { $0.table == table && result[$0.id] != nil }.count
                return taken + 1 >= place.tables[table].chairs.count
            }
            guard !free.isEmpty else { break }
            result[free[dice.roll(free.count)]] = person
        }
        if let mine { result[mine] = nil }
        return result
    }
    private static func shuffled(at date: Date) -> ([Regular], Dice) {
        var dice = Dice("\(Int((date.timeIntervalSinceReferenceDate / 7200).rounded(.down)))")
        var people = all
        for i in people.indices.reversed() where i > 0 { people.swapAt(i, dice.roll(i + 1)) }
        return (people, dice)
    }
    /// The two who are out for a walk instead.
    static func strolling(at date: Date) -> [Regular] { Array(shuffled(at: date).0.suffix(2)) }
}

// MARK: My Room

/// Something placed in My Room. There is one of each item, so the item is its name.
struct Placed: Codable, Equatable, Identifiable {
    var item: Item
    /// The middle of its base. For something on a table, this counts from the table’s own middle and base, in table widths.
    var spot: Spot
    var flipped: Bool?
    var on: Item?
    /// One of the item’s `styles`, unless it’s the first.
    var style: String?
    var picture: String { style.map { "\(item.id)-\($0)" } ?? item.id }
    var id: Item { item }
}

extension Item {
    enum Zone { case rug, floor, wall, small }
    /// Where a buddy sits: tucked in behind it, or on top of it.
    enum Perch { case behind, upon }
    var zone: Zone {
        switch self {
        case .rug, .rugCheck, .rugCloud, .rugBerry, .rugBear, .rugTatami, .rugHeart: return .rug
        case .wallShelf, .wallArt, .wallClock, .lanterns: return .wall
        default: return kind == .desktop ? .small : .floor
        }
    }
    var perch: Perch? {
        switch self {
        case .lowTable, .kotatsu, .makeupTable, .desk: return .behind
        case .seat, .tatamiBed, .floorCushion, .sofa, .canopyBed, .beanbag: return .upon
        default: return nil
        }
    }
    /// Small things can stand on these. The height is where its top is, in its own widths above its base.
    var top: Double? {
        switch self {
        case .lowTable: return 0.36
        case .kotatsu: return 0.5
        case .makeupTable: return 0.44
        case .wallShelf: return 0.2
        case .chest: return 0.8
        case .desk: return 0.62
        case .piano: return 0.81
        case .fireplace: return 0.77
        default: return nil
        }
    }
    /// How far down the picture its top reaches. Tables show much more of it than shelves do.
    var topEdge: Double {
        guard let top else { return 0 }
        switch self {
        case .wallShelf, .chest, .piano, .fireplace: return top - 0.08
        case .desk: return top - 0.16
        default: return top * 0.62
        }
    }
    /// What it says when it’s tapped in the room.
    var line: String? {
        switch self {
        case .teaSet: return "Whisk, whisk, whisk…"
        case .piano: return "Plink, plonk, plink!"
        case .catTower, .kitten: return "Purr…"
        case .wallClock: return "Cuckoo! Cuckoo!"
        case .barre: return "First position, and plié…"
        case .standMirror, .makeupTable: return "Looking lovely today."
        case .monstera: return "A brand new leaf!"
        case .cakeStand: return "Just one more. For studying."
        case .fish: return "Blub."
        default: return nil
        }
    }
    /// The parts of the shop’s furniture page, and of the room decorator.
    enum Group: String, CaseIterable, Identifiable {
        case seats = "Beds and seats", tables = "Tables", storage = "Storage", cosy = "Cosy corners", wall = "On the wall", rugs = "Rugs"
        var id: String { rawValue }
    }
    var group: Group {
        switch zone {
        case .rug: return .rugs
        case .wall: return .wall
        default: break
        }
        switch self {
        case .lowTable, .kotatsu, .makeupTable, .desk: return .tables
        case .seat, .tatamiBed, .floorCushion, .sofa, .canopyBed, .beanbag: return .seats
        case .cabinet, .bookcase, .chest, .armoire, .clothesRack: return .storage
        default: return .cosy
        }
    }
    /// How far off the floor the shoes are for someone sitting on it, in its own widths.
    var lift: Double {
        switch self {
        case .seat: return 0.12
        case .sofa: return 0.08
        case .beanbag: return 0.1
        case .tatamiBed, .canopyBed: return 0.06
        default: return -0.02
        }
    }
    /// The mirror is on the left of the make-up table, so a buddy sits to the right.
    var aside: Double { self == .makeupTable ? 0.16 : 0 }
    /// These light up when tapped.
    var glows: Bool { [.lamp, .moon, .nightstand, .paperLamp, .twinkle, .toadstool, .snowglobe, .fireplace, .lanterns].contains(self) }
    /// Its width at the front of the room, where the whole room is 1 wide.
    var width: Double {
        switch self {
        case .rug, .rugCheck, .rugCloud, .rugTatami: return 0.46
        case .canopyBed, .rugBerry, .rugBear: return 0.44
        case .tatamiBed, .barre, .lanterns: return 0.42
        case .sofa, .rugHeart: return 0.38
        case .desk: return 0.35
        case .fireplace: return 0.33
        case .piano: return 0.31
        case .clothesRack: return 0.28
        case .monstera: return 0.26
        case .armoire: return 0.25
        case .catTower: return 0.2
        case .beanbag: return 0.19
        case .standMirror, .teaSet: return 0.16
        case .wallArt: return 0.13
        case .wallClock: return 0.12
        case .lowTable, .kotatsu, .makeupTable, .foldingScreen: return 0.32
        case .bookcase, .blossomTree, .twinkle: return 0.29
        case .cabinet, .chest: return 0.27
        case .seat: return 0.26
        case .wallShelf: return 0.22
        case .nightstand, .toadstool: return 0.19
        case .floorCushion: return 0.17
        case .surfboard, .paperLamp: return 0.16
        case .mug, .pencilPot: return 0.065
        case .lamp, .sakura, .flowers, .shelf: return 0.11
        default: return 0.09
        }
    }
    /// Patterns to choose from. The first is the one it came with.
    var styles: [(name: String, id: String?)] {
        switch self {
        case .tatamiBed: return [("Flowers", nil), ("Stars", "stars"), ("Clouds", "clouds"), ("Checks", "checks")]
        case .wallArt: return [("Swan", nil), ("Flowers", "flowers"), ("Cat", "cat")]
        default: return []
        }
    }
    var canRecolour: Bool { kind == .furniture }
    /// The first is the way it was painted.
    static let tints: [(name: String, color: UInt32)] = [("Original", 0), ("Rose", 0xD98A94), ("Sage", 0x93AD86), ("Sky", 0x8AA9C6), ("Honey", 0xDDB061),
                                                       ("Lilac", 0xA894BE), ("Cream", 0xEADCC2), ("Berry", 0x9C4F62), ("Ink", 0x55596E)]
}

extension Profile {
    static let firstRoom = [Placed(item: .lowTable, spot: Spot(x: 0.5, y: 0.96)),
                            Placed(item: .books, spot: Spot(x: -0.34, y: 0.30), on: .lowTable), Placed(item: .mug, spot: Spot(x: 0.34, y: 0.28), on: .lowTable)]
    /// Moves a room from before furniture could stand anywhere.
    static func moved(_ setup: [Slot: Item]) -> [Placed] {
        var room = [Placed(item: .lowTable, spot: Spot(x: 0.5, y: 0.96))]
        if let item = setup[.floor] { room.append(Placed(item: item, spot: Spot(x: 0.27, y: 0.76))) }
        if let item = setup[.corner] { room.append(Placed(item: item, spot: Spot(x: 0.73, y: 0.76))) }
        if let item = setup[.left] { room.append(Placed(item: item, spot: Spot(x: -0.34, y: 0.30), on: .lowTable)) }
        if let item = setup[.right] { room.append(Placed(item: item, spot: Spot(x: 0.34, y: 0.30), on: .lowTable)) }
        return room
    }
    func placed(_ item: Item) -> Placed? { decor.first { $0.item == item } }
    /// Keeps things on the floor or the wall, whichever suits them.
    static func settle(_ spot: Spot, _ item: Item) -> Spot {
        let range: ClosedRange<Double> = item.zone == .wall ? 0.16...0.52 : 0.62...1.0
        return Spot(x: min(0.97, max(0.03, spot.x)), y: min(range.upperBound, max(range.lowerBound, spot.y)))
    }
    /// Where something stands in the room, and how large it is drawn there.
    func standing(_ thing: Placed) -> (spot: Spot, scale: Double) {
        guard let base = thing.on, let host = placed(base) else {
            return (thing.spot, thing.item.zone == .wall ? 0.8 : depth(thing.spot.y))
        }
        let (spot, scale) = standing(host)
        let width = base.width * scale
        // A room picture is one and a half times as wide as it is tall.
        return (Spot(x: spot.x + thing.spot.x * width, y: spot.y - thing.spot.y * width * 1.5), scale)
    }
    /// Puts something down. A small thing dropped over a table top stays on it, and moves with it.
    mutating func place(_ item: Item, at spot: Spot) {
        guard owned.contains(item), item.kind == .furniture || item.kind == .desktop else { return }
        var next = placed(item) ?? Placed(item: item, spot: spot)
        (next.spot, next.on) = (Profile.settle(spot, item), nil)
        if item.zone == .small {
            // The table nearest the front wins.
            for host in decor.sorted(by: { standing($0).spot.y > standing($1).spot.y }) where host.item != item && host.on == nil {
                guard let top = host.item.top else { continue }
                let (base, scale) = standing(host)
                let width = host.item.width * scale
                let x = (spot.x - base.x) / width, y = (base.y - spot.y) / (width * 1.5)
                if abs(x) <= 0.5, y > host.item.topEdge - 0.1, y < top + 0.22 {
                    next.on = host.item
                    next.spot = Spot(x: min(0.42, max(-0.42, x)), y: min(top - 0.03, max(host.item.topEdge, y)))
                    break
                }
            }
        }
        decor.removeAll { $0.item == item }
        decor.append(next)
    }
    /// Puts something new in the room, somewhere sensible.
    mutating func bringHome(_ item: Item) {
        guard placed(item) == nil else { return }
        let tables = decor.filter { $0.item.top != nil && $0.on == nil }
        // Your buddy’s own table comes first.
        if item.zone == .small, let table = tables.first(where: { $0.item == homeSeat?.item }) ?? tables.first {
            let taken = decor.filter { $0.on == table.item }.map(\.spot.x)
            let x = [-0.34, 0.34, -0.18, 0.18].first { x in !taken.contains { abs($0 - x) < 0.12 } } ?? 0
            decor.append(Placed(item: item, spot: Spot(x: x, y: (table.item.top ?? 0.3) - 0.06), on: table.item))
            return
        }
        let choices: [Double] = item.zone == .wall ? [0.3, 0.7, 0.5] : [0.24, 0.76, 0.5, 0.36, 0.64]
        let y = item.zone == .wall ? 0.34 : item.zone == .rug ? 0.93 : 0.74
        let taken = decor.filter { $0.on == nil && $0.item.zone == item.zone && abs($0.spot.y - y) < 0.12 }.map(\.spot.x)
        place(item, at: Spot(x: item.zone == .rug ? 0.5 : choices.first { x in !taken.contains { abs($0 - x) < 0.13 } } ?? 0.5, y: y))
    }
    /// Puts something away. What stood on it goes away too.
    mutating func putAway(_ item: Item) {
        decor.removeAll { $0.item == item || $0.on == item }
        if roomSeat == item { roomSeat = nil }
    }
    /// Rugs lie under everything. Then the back of the room is drawn first, and things on a table after the table.
    var paintingOrder: [Placed] {
        func rank(_ thing: Placed) -> (Int, Double, Int, Double) {
            let zone = thing.item.zone == .rug ? 0 : thing.item.zone == .wall && thing.on == nil ? 0 : 1
            if let host = thing.on.flatMap(placed) {
                return (host.item.zone == .wall ? 0 : 1, host.spot.y, 1, -thing.spot.y)
            }
            return (zone, thing.spot.y, 0, 0)
        }
        return decor.sorted { rank($0) < rank($1) }
    }
    /// The furniture your buddy uses in My Room. Without any, they sit on the floor.
    var homeSeat: Placed? {
        if let roomSeat, let chosen = placed(roomSeat) { return chosen }
        return decor.filter { $0.item.perch != nil }.max { $0.spot.y < $1.spot.y }
    }
    /// Where your buddy is, here or in a public room.
    var sitting: Sitting {
        guard place == .bedroom else { return place.sitting(at: place.seats[seat]) }
        guard let thing = homeSeat else { return Sitting(x: 0.5, y: 0.93, width: 0.2, upon: true) }
        let (spot, scale) = standing(thing), width = thing.item.width * scale
        let x = spot.x + thing.item.aside * width * (thing.flipped == true ? -1 : 1)
        if thing.item.perch == .behind {
            return Sitting(x: x, y: spot.y - (thing.item.top ?? 0.35) * width * 1.5, width: 0.22 * scale, upon: false)
        }
        return Sitting(x: x, y: spot.y - thing.item.lift * width * 1.5, width: 0.22 * scale, upon: true)
    }
    /// Your seat in a public room.
    var seat: Int {
        let saved = seats[place.rawValue] ?? place.usualSeat
        return place.seats.indices.contains(saved) ? saved : place.usualSeat
    }
    func neighbours(at date: Date) -> [Regular] {
        guard place != .bedroom else { return [] }
        let all = place.seats, table = all[seat].table
        return Regular.seated(in: place, at: date, mine: seat).filter { all[$0.key].table == table }.sorted { $0.key < $1.key }.map(\.value)
    }
}

// MARK: Town

/// The streets of the town, as points joined by paths.
struct TownMap {
    static let height = 1.5
    let points: [Spot]
    let paths: [(Int, Int)]
    /// The point outside each door.
    let doors: [Place: Int]
    /// The point outside the shop.
    var shop: Int?

    /// The painted town. Tools/buddy/town.py draws the streets to the same points.
    static let town = TownMap(
        points: [Spot(x: 0.50, y: 0.58), Spot(x: 0.64, y: 0.74), Spot(x: 0.50, y: 0.92), Spot(x: 0.36, y: 0.74), Spot(x: 0.38, y: 0.50), Spot(x: 0.25, y: 0.46),
                 Spot(x: 0.62, y: 0.50), Spot(x: 0.75, y: 0.46), Spot(x: 0.21, y: 0.86), Spot(x: 0.79, y: 0.86), Spot(x: 0.50, y: 1.30), Spot(x: 0.25, y: 1.30),
                 Spot(x: 0.76, y: 1.30), Spot(x: 0.50, y: 0.30), Spot(x: 0.50, y: 1.44),
                 Spot(x: 0.36, y: 0.868), Spot(x: 0.64, y: 0.868)],
        paths: [(0, 1), (1, 2), (2, 3), (3, 0), (0, 4), (4, 5), (0, 6), (6, 7), (8, 15), (15, 2), (15, 3), (9, 16), (16, 2), (16, 1), (2, 10), (10, 11), (10, 12), (0, 13), (10, 14)],
        doors: [.library: 5, .hall: 7, .cafe: 8, .tea: 9, .bedroom: 11], shop: 12)

    /// The nearest place on a street, and the street it is on.
    func nearest(_ spot: Spot) -> (spot: Spot, path: Int) {
        var best = (spot: points[0], path: 0), least = Double.infinity
        for (n, path) in paths.enumerated() {
            let a = points[path.0], b = points[path.1]
            let dx = b.x - a.x, dy = b.y - a.y, length = dx * dx + dy * dy
            let t = length == 0 ? 0 : min(1, max(0, ((spot.x - a.x) * dx + (spot.y - a.y) * dy) / length))
            let here = a.toward(b, t), away = here.distance(to: spot)
            if away < least { best = (here, n); least = away }
        }
        return best
    }
    /// The shortest walk along the streets.
    func route(from start: Spot, to end: Spot) -> [Spot] {
        let a = nearest(start), b = nearest(end)
        if a.path == b.path { return tidy([start, a.spot, b.spot]) }
        var cost = [Double](repeating: .infinity, count: points.count)
        var previous = [Int?](repeating: nil, count: points.count)
        var left = Set(points.indices)
        for p in [paths[a.path].0, paths[a.path].1] { cost[p] = a.spot.distance(to: points[p]) }
        // In the points’ own order. A set’s order changes, and of two equally long ways round the square
        // it would pick a different one each time, so people out for a walk would jump between them.
        while let here = points.indices.filter(left.contains).min(by: { cost[$0] < cost[$1] }), cost[here] < .infinity {
            left.remove(here)
            for path in paths where path.0 == here || path.1 == here {
                let next = path.0 == here ? path.1 : path.0
                let total = cost[here] + points[here].distance(to: points[next])
                if total < cost[next] { cost[next] = total; previous[next] = here }
            }
        }
        let ends = [paths[b.path].0, paths[b.path].1]
        guard var step = ends.min(by: { cost[$0] + points[$0].distance(to: b.spot) < cost[$1] + points[$1].distance(to: b.spot) }),
              cost[step] < .infinity else { return [start] }
        var walk = [points[step]]
        while let before = previous[step] { walk.append(points[before]); step = before }
        return tidy([start, a.spot] + walk.reversed() + [b.spot])
    }
    private func tidy(_ walk: [Spot]) -> [Spot] {
        var result = [Spot]()
        for spot in walk where result.isEmpty || result[result.count - 1].distance(to: spot) > 0.0005 { result.append(spot) }
        return result
    }
    func door(near spot: Spot, within reach: Double = 0.045) -> Place? {
        doors.filter { points[$0.value].distance(to: spot) <= reach }.min { points[$0.value].distance(to: spot) < points[$1.value].distance(to: spot) }?.key
    }
    func atShop(_ spot: Spot, within reach: Double = 0.045) -> Bool { shop.map { points[$0].distance(to: spot) <= reach } ?? false }
    /// Where someone out for a walk is now. They go round three doors, at half your speed.
    func stroll(_ person: Regular, at date: Date) -> (spot: Spot, left: Bool) {
        var dice = Dice(person.id), ends = Array(doors.values).sorted() + [shop].compactMap { $0 }
        let stops = (0..<3).map { _ in points[ends.remove(at: dice.roll(ends.count))] }
        let steps = route(from: stops[0], to: stops[1]) + route(from: stops[1], to: stops[2]).dropFirst() + route(from: stops[2], to: stops[0]).dropFirst()
        let lap = Walk(steps: steps, began: Date(timeIntervalSinceReferenceDate: 0))
        let now = (date.timeIntervalSinceReferenceDate * 0.5).truncatingRemainder(dividingBy: lap.duration)
        let here = lap.at(lap.began.addingTimeInterval(now))
        return (here.spot, here.left)
    }
    func outside(_ place: Place) -> Spot { points[doors[place] ?? 0] }
}

/// A walk in progress.
struct Walk: Equatable {
    let steps: [Spot]
    let began: Date
    static let speed = 0.24     // Map widths each second.
    var length: Double { zip(steps, steps.dropFirst()).reduce(0) { $0 + $1.0.distance(to: $1.1) } }
    var duration: Double { length / Walk.speed }
    func at(_ now: Date) -> (spot: Spot, left: Bool, done: Bool) {
        var remaining = max(0, now.timeIntervalSince(began)) * Walk.speed
        var left = false
        for (a, b) in zip(steps, steps.dropFirst()) {
            let part = a.distance(to: b)
            if abs(b.x - a.x) > 0.001 { left = b.x < a.x }
            if remaining < part { return (a.toward(b, remaining / part), left, false) }
            remaining -= part
        }
        return (steps.last ?? Spot(x: 0, y: 0), left, true)
    }
}
