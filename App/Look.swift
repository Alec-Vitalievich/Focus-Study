import Foundation

/// How a buddy looks. Colours are plain numbers, so any colour can be picked.
struct Look: Codable, Hashable {
    enum Hair: String, Codable, CaseIterable {
        case bob, long, waves, ringlets, braids, pigtails, pony, halfup, buns, puffs, curls, crop, shaved
        var name: String {
            switch self {
            case .bob: return "Bob"
            case .long: return "Long"
            case .waves: return "Waves"
            case .ringlets: return "Ringlets"
            case .braids: return "Braids"
            case .pigtails: return "Pigtails"
            case .pony: return "Side pony"
            case .halfup: return "Half up"
            case .buns: return "Buns"
            case .puffs: return "Puffs"
            case .curls: return "Curls"
            case .crop: return "Crop"
            case .shaved: return "Shaved"
            }
        }
    }
    enum Fringe: String, Codable, CaseIterable {
        case airy, parted, drift, swept, full, back, curly, crop
        var name: String { ["Airy", "Curtain", "Drifting", "Side-swept", "Full", "Swept back", "Curly", "Short"][Fringe.allCases.firstIndex(of: self)!] }
    }
    enum Eyes: String, Codable, CaseIterable {
        case sparkly, lashes, inky, sleepy, dot, happy
        var name: String { ["Sparkly", "Long lashes", "Inky", "Sleepy", "Button", "Smiling"][Eyes.allCases.firstIndex(of: self)!] }
    }
    /// Pupils sit together, towards the nose, unless you choose something else.
    enum Gaze: String, Codable, CaseIterable {
        case together, ahead, left, right, down, around
        var name: String { ["Together", "Ahead", "Left", "Right", "Down", "Looking around"][Gaze.allCases.firstIndex(of: self)!] }
    }
    enum Brows: String, Codable, CaseIterable {
        case soft, worried, straight
        var name: String { ["Soft", "Worried", "Straight"][Brows.allCases.firstIndex(of: self)!] }
    }
    enum Mouth: String, Codable, CaseIterable {
        case pout, smile, cat, open, grin
        var name: String { ["Pout", "Smile", "Cat", "Oh!", "Grin"][Mouth.allCases.firstIndex(of: self)!] }
    }
    enum Tie: String, Codable, CaseIterable {
        case bow, clips, headband, ribbons
        var name: String { ["Bow", "Clips", "Headband", "Two ribbons"][Tie.allCases.firstIndex(of: self)!] }
    }

    var skin: UInt32 = 0xF9D3B4
    var face = 0
    var blush = true
    var freckles = true
    var eyes = Eyes.sparkly
    var iris: UInt32 = 0x33201A
    var gaze = Gaze.together
    var brows = Brows.soft
    var mouth = Mouth.pout
    var hair = Hair.bob
    var fringe = Fringe.airy
    var color: UInt32 = 0x5A3324
    /// The colour the ends of the hair are dipped in.
    var tips: UInt32?
    var tie: Tie?
    var tieColor: UInt32 = 0xF2A3B5
    var blossom = false
    var glasses = false
    var outfit = Item.peach
    /// The outfit’s own colour, unless another was picked.
    var dye: UInt32?
    /// Something from the shop, worn as well as the rest.
    var extra: Item?

    static let faces = ["Round", "Heart", "Soft square"]
    static let skins: [UInt32] = [0xFCE7D8, 0xF9D3B4, 0xF1C197, 0xE5AE82, 0xCF9161, 0xB5774B, 0x98593B, 0x7A4630, 0x5C3426]
    static let hairs: [(name: String, color: UInt32)] = [
        ("Black", 0x2E2629), ("Soft black", 0x39313C), ("Dark brown", 0x5A3324), ("Chestnut", 0x784332), ("Caramel", 0xA8703F), ("Honey", 0xD9A24B),
        ("Blonde", 0xEBC77C), ("Cream", 0xEFE3CC), ("Silver", 0xB9C2CF), ("Ginger", 0xC4552F), ("Cherry", 0xB13A3F), ("Rose", 0xD65F7E),
        ("Pink", 0xEE9CB0), ("Peach", 0xF3B38F), ("Lilac", 0xB79AD6), ("Violet", 0x7C5AA6), ("Navy", 0x3B4A78), ("Sky", 0x7FA9DB),
        ("Teal", 0x4E9C9A), ("Mint", 0x97CDB5)]
    static let irises: [(name: String, color: UInt32)] = [
        ("Ink", 0x33201A), ("Dark brown", 0x4A2A1C), ("Brown", 0x7A4A2A), ("Hazel", 0x93793B), ("Amber", 0xC98A2E), ("Green", 0x4F8A4B), ("Teal", 0x3C8C8C),
        ("Blue", 0x4A7FB5), ("Grey", 0x75808C), ("Violet", 0x7B57A8), ("Rose", 0xC25B78)]
    static let ribbons: [(name: String, color: UInt32)] = [
        ("Pink", 0xF2A3B5), ("Red", 0xC9414F), ("Gold", 0xE8B64C), ("Mint", 0x93CDB4), ("Sky", 0x8DB9DE), ("Lilac", 0xBBA3DB), ("Cream", 0xF6E9D2), ("Black", 0x3A3035)]
    static let dyes: [(name: String, color: UInt32)] = [
        ("Rose", 0xE58A9A), ("Coral", 0xEE8F78), ("Honey", 0xE6B455), ("Sage", 0x93B08A), ("Mint", 0x8FCDB6), ("Sky", 0x86B4DC), ("Navy", 0x4C5788),
        ("Lilac", 0xB49BD3), ("Plum", 0x7E4C72), ("Berry", 0xB84F69), ("Cocoa", 0x8E624A), ("Cream", 0xF6E9D2), ("Charcoal", 0x544E58)]

    /// What the outfit is painted in.
    var fabric: UInt32 { dye ?? outfit.fabric }
    /// Someone completely new, in clothes you own.
    static func surprise(from owned: Set<Item>) -> Look {
        var look = Look()
        look.skin = skins.randomElement()!
        look.face = faces.indices.randomElement()!
        look.freckles = Bool.random()
        look.eyes = Eyes.allCases.randomElement()!
        look.iris = irises.randomElement()!.color
        look.brows = Brows.allCases.randomElement()!
        look.mouth = Mouth.allCases.randomElement()!
        look.hair = Hair.allCases.randomElement()!
        look.fringe = Fringe.allCases.randomElement()!
        look.color = hairs.randomElement()!.color
        if Int.random(in: 0..<4) == 0 { look.tips = hairs.randomElement()!.color }
        look.tie = Bool.random() ? Tie.allCases.randomElement() : nil
        look.tieColor = ribbons.randomElement()!.color
        look.glasses = Int.random(in: 0..<4) == 0
        look.outfit = owned.filter { $0.kind == .outfit }.randomElement() ?? .peach
        if Int.random(in: 0..<3) == 0 { look.dye = dyes.randomElement()!.color }
        return look
    }
}

extension Item {
    var fabric: UInt32 {
        switch self {
        case .peach: return 0xE9A9A6
        case .mint: return 0x93C2A3
        case .blue: return 0x83AEDB
        case .kimono: return 0xE07F9C
        case .indigo: return 0x5B5F93
        case .honey: return 0xE3B455
        case .berry: return 0xB84F69
        case .strawberry: return 0xE27483
        case .night: return 0x4C5288
        case .cloud: return 0xA9D3E8
        case .cardigan: return 0xF1BFC7
        case .maple: return 0xBE7440
        case .snowflake: return 0x6394BC
        case .moonrobe: return 0x7867AE
        default: return 0xFBF1DF       // The sailor top and the seaside stripes.
        }
    }
}

extension Look {
    /// The app icon that looks most like this buddy. iOS only shows icons that came with the app,
    /// so Tools/buddy/icons.py draws one for each of these hairstyles, hair colours and skin tones.
    var icon: String {
        func nearest(_ color: UInt32, _ list: [UInt32]) -> Int {
            func parts(_ v: UInt32) -> [Double] { [16, 8, 0].map { Double(v >> UInt32($0) & 255) } }
            let mine = parts(color)
            func distance(_ other: UInt32) -> Double { zip(mine, parts(other)).reduce(0) { $0 + ($1.0 - $1.1) * ($1.0 - $1.1) } }
            return list.indices.min { distance(list[$0]) < distance(list[$1]) }!
        }
        let cut: String
        switch hair {
        case .crop, .shaved, .curls, .puffs, .buns: cut = hair.rawValue
        case .bob: cut = "bob-" + bangs
        case .braids, .pigtails, .pony: cut = "tied-" + bangs
        default: cut = "long-" + bangs
        }
        return "Buddy-\(cut)-\(nearest(color, Look.iconHairs))-\(nearest(skin, Look.iconSkins))"
    }
    private var bangs: String {
        switch fringe {
        case .curly, .crop: return Fringe.airy.rawValue
        case .back: return Fringe.parted.rawValue
        default: return fringe.rawValue
        }
    }
    static let iconHairs: [UInt32] = [0x2B2427, 0x5A3324, 0xC4552F, 0xE3B566, 0xC3CAD4, 0xEE9CB0, 0xB79AD6, 0x7FA9DB]
    static let iconSkins: [UInt32] = [0xFBD9BD, 0xCF9161, 0x7A4630]
    static let iconCuts = ["bob", "long", "tied"].flatMap { cut in [Fringe.airy, .parted, .drift, .swept, .full].map { "\(cut)-\($0.rawValue)" } } + ["crop", "shaved", "curls", "puffs", "buns"]

    /// Looks saved before 2.0.0 are numbers in shorter lists.
    private struct Before2: Decodable {
        var skin, face, eyes, hair, color, accessory: Int
        var outfit: Item
        var extra: Item?
    }
    init(from decoder: Decoder) throws {
        self.init()
        if let old = try? Before2(from: decoder) {
            func pick<T>(_ list: [T], _ n: Int) -> T { list.indices.contains(n) ? list[n] : list[0] }
            skin = pick([0xFCE7D8, 0xF9D3B4, 0xE5AE82, 0xB5774B, 0x98593B, 0x5C3426], old.skin)
            face = Look.faces.indices.contains(old.face) ? old.face : 0
            eyes = pick([.sparkly, .happy, .lashes, .dot], old.eyes)
            (hair, fringe) = pick([(.bob, .airy), (.crop, .crop), (.buns, .parted), (.waves, .parted), (.curls, .curly), (.shaved, .crop)], old.hair)
            color = pick([0x39313C, 0x784332, 0xB9633B, 0xEBC77C, 0xEE9CB0, 0x8F729F, 0x4F7792, 0xEFE3CC], old.color)
            blossom = old.accessory == 1
            glasses = old.accessory == 2
            tie = old.accessory == 3 ? .bow : nil
            outfit = old.outfit
            extra = old.extra
            return
        }
        // Every property goes here, so a look saved before one was added keeps the default.
        let c = try decoder.container(keyedBy: CodingKeys.self)
        try c.read(.skin, into: &skin)
        try c.read(.face, into: &face)
        try c.read(.blush, into: &blush)
        try c.read(.freckles, into: &freckles)
        try c.read(.eyes, into: &eyes)
        try c.read(.iris, into: &iris)
        try c.read(.gaze, into: &gaze)
        try c.read(.brows, into: &brows)
        try c.read(.mouth, into: &mouth)
        try c.read(.hair, into: &hair)
        try c.read(.fringe, into: &fringe)
        try c.read(.color, into: &color)
        tips = try c.decodeIfPresent(UInt32.self, forKey: .tips)
        tie = try c.decodeIfPresent(Tie.self, forKey: .tie)
        try c.read(.tieColor, into: &tieColor)
        try c.read(.blossom, into: &blossom)
        try c.read(.glasses, into: &glasses)
        try c.read(.outfit, into: &outfit)
        dye = try c.decodeIfPresent(UInt32.self, forKey: .dye)
        extra = try c.decodeIfPresent(Item.self, forKey: .extra)
    }
}
