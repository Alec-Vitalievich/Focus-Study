import Foundation

/// Rooms, seats, people and the walk through town.
func checkWorld() throws {
    let start = Date(timeIntervalSinceReferenceDate: 820_000_000)
    for place in Place.allCases where place != .bedroom {
        let seats = place.seats
        precondition(seats.count >= 8 && seats.map(\.id) == Array(seats.indices) && seats.allSatisfy { (0.02...0.98).contains($0.x) })
        precondition(seats.indices.contains(place.usualSeat))
        var busy = 0
        for visit in 0..<60 {
            let now = start.addingTimeInterval(Double(visit) * 7200)
            let people = Regular.seated(in: place, at: now, mine: nil)
            precondition(people == Regular.seated(in: place, at: now, mine: nil) && people.keys.allSatisfy(seats.indices.contains))
            precondition(Set(people.values.map(\.id)).count == people.count)
            for table in place.tables.indices { precondition(seats.contains { $0.table == table && people[$0.id] == nil }, "A full table") }
            // Sitting down doesn’t make the others move.
            if let taken = people.keys.first {
                let with = Regular.seated(in: place, at: now, mine: taken)
                precondition(with[taken] == nil && with.count == people.count - 1 && with.allSatisfy { people[$0.key] == $0.value })
            }
            busy += people.count
        }
        precondition(busy >= 80, "\(place) is too quiet")
    }
    let visit = Place.allCases.filter { $0 != .bedroom }.flatMap { Regular.seated(in: $0, at: start, mine: nil).values.map(\.id) }
    precondition(Set(visit).count == visit.count, "Someone is in two places")
    precondition(Set(Regular.all.map(\.id)).count == Regular.all.count)

    var p = Profile()
    p.place = .tea
    p.seats["Tea"] = 99
    precondition(p.seat == Place.tea.usualSeat)
    // Finishing a session beside someone counts. Stopping early doesn’t.
    let moment = (0..<200).map { start.addingTimeInterval(Double($0) * 7200) }.first { !p.neighbours(at: $0).isEmpty }!
    let friend = p.neighbours(at: moment)[0]
    p.begin(at: moment.addingTimeInterval(-60), seconds: 60)
    _ = p.finish(at: moment)
    precondition(p.met == [friend.id: 1])
    p.begin(at: moment, seconds: 600)
    _ = p.finish(at: moment.addingTimeInterval(30))
    precondition(p.met == [friend.id: 1])

    // Looks. Older ones were numbers, and each number still means the same style.
    let old = try JSONDecoder().decode(Look.self, from: Data(#"{"skin":5,"face":2,"eyes":1,"hair":4,"color":4,"accessory":3,"outfit":"kimono","extra":"ears"}"#.utf8))
    precondition(old.skin == 0x5C3426 && old.face == 2 && old.eyes == .happy && old.hair == .curls && old.fringe == .curly && old.color == 0xEE9CB0)
    precondition(old.tie == .bow && !old.glasses && !old.blossom && old.outfit == .kimono && old.extra == .ears && old.gaze == .together)
    let early = try JSONDecoder().decode(Look.self, from: Data(#"{"hair":"waves"}"#.utf8))
    precondition(early.hair == .waves && early.skin == Look().skin && early.tips == nil)
    for _ in 0..<40 {
        let look = Look.surprise(from: [.peach, .sailor])
        let copy = try JSONDecoder().decode(Look.self, from: JSONEncoder().encode(look))
        precondition(copy == look && [.peach, .sailor].contains(look.outfit))
    }
    for person in Regular.all { precondition(person.look.gaze == .together && person.look.outfit.kind == .outfit) }

    // My Room.
    p = Profile()
    precondition(p.usable && p.homeSeat?.item == .lowTable)
    p.balance = 9000
    for item in Item.allCases where item.kind == .furniture || item.kind == .desktop {
        if !item.free { precondition(item.gift != nil || p.buy(item)) }
        guard p.owned.contains(item) else { continue }
        p.bringHome(item)
        precondition(p.placed(item) != nil && p.usable, item.rawValue)
        let (spot, scale) = p.standing(p.placed(item)!)
        precondition((0...1).contains(spot.x) && (0.1...1).contains(spot.y) && scale > 0, "\(item) is outside the room")
    }
    precondition(p.paintingOrder.count == p.decor.count)
    let order = p.paintingOrder.map(\.item)
    precondition(order.firstIndex(of: .books)! > order.firstIndex(of: .lowTable)! && order.firstIndex(of: .rug)! < order.firstIndex(of: .lowTable)!)
    // Things on a table move with it, and go away with it.
    let before = p.standing(p.placed(.mug)!).spot
    p.place(.lowTable, at: Spot(x: 0.3, y: 0.96))
    let after = p.standing(p.placed(.mug)!).spot
    precondition(abs(after.x - before.x + 0.2) < 0.0001 && p.placed(.mug)?.on == .lowTable)
    // Dropped where it is drawn, a thing stays where it was.
    p.place(.mug, at: after)
    precondition(p.placed(.mug)?.on == .lowTable && p.standing(p.placed(.mug)!).spot.distance(to: after) < 0.0001)
    p.place(.mug, at: Spot(x: 0.9, y: 0.1))
    precondition(p.placed(.mug)!.on == nil && p.placed(.mug)!.spot.y == 0.62)
    p.roomSeat = .lowTable
    p.putAway(.lowTable)
    precondition(p.placed(.books) == nil && p.roomSeat == nil && p.usable && p.homeSeat != nil)
    p.decor = []
    precondition(p.homeSeat == nil && p.usable)
    let back = try JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(p))
    precondition(back.decor.isEmpty, "An emptied room stays empty")
    for bad in [[Placed(item: .mug, spot: Spot(x: 0, y: 0), on: .lowTable)], [Placed(item: .trophy, spot: Spot(x: 0.5, y: 0.8))],
                [Placed(item: .rug, spot: Spot(x: 0.5, y: 0.8)), Placed(item: .rug, spot: Spot(x: 0.5, y: 0.8))]] {
        p.decor = bad
        precondition(!p.usable)
    }
    precondition(Item.allCases.filter { $0.kind == .treat }.count == 7)

    // A square with a dead end.
    let map = TownMap(points: [Spot(x: 0, y: 0), Spot(x: 1, y: 0), Spot(x: 1, y: 1), Spot(x: 0, y: 1), Spot(x: 0.5, y: 0.5)],
                      paths: [(0, 1), (1, 2), (2, 3), (3, 0), (0, 4)], doors: [.cafe: 2, .bedroom: 4])
    precondition(map.nearest(Spot(x: 0.5, y: -0.2)).spot == Spot(x: 0.5, y: 0))
    let walk = Walk(steps: map.route(from: Spot(x: 0, y: 0.9), to: Spot(x: 1, y: 0.8)), began: start)
    precondition(abs(walk.length - 1.3) < 0.0001 && walk.steps.count == 4, "\(walk.steps)")
    precondition(walk.at(start).spot == Spot(x: 0, y: 0.9) && walk.at(start + walk.duration / 2).spot.x > 0)
    let end = walk.at(start + walk.duration + 1)
    precondition(end.done && end.spot.distance(to: Spot(x: 1, y: 0.8)) < 0.0001)
    precondition(map.route(from: Spot(x: 0.2, y: 0), to: Spot(x: 0.7, y: 0)).count == 2)
    let town = TownMap.town
    for place in Place.allCases {
        precondition(town.door(near: town.outside(place)) == place)
        let there = Walk(steps: town.route(from: town.points[14], to: town.outside(place)), began: start)
        precondition(there.duration < 12 && there.at(start + there.duration + 0.1).spot.distance(to: town.outside(place)) < 0.0001)
        var there2 = Profile()
        there2.place = place
        precondition((0...1).contains(there2.sitting.x) && (0.4...1).contains(there2.sitting.y) && there2.sitting.width > 0.1)
        precondition(Set(place.sights.map(\.id)).count == place.sights.count && place.sights.allSatisfy { !$0.lines.isEmpty && ($0.picture != nil || $0.height > 0) })
    }
    precondition(town.atShop(town.points[12]) && !town.atShop(town.points[0]))
    let walkers = Regular.strolling(at: start)
    precondition(walkers.count == 2 && Set(visit).isDisjoint(with: walkers.map(\.id)))
    for second in stride(from: 0.0, to: 90, by: 0.5) {
        for person in walkers {
            let a = town.stroll(person, at: start + second).spot
            precondition(town.nearest(a).spot.distance(to: a) < 0.001 && a.distance(to: town.stroll(person, at: start + second + 0.5).spot) < 0.1)
        }
    }
    // Two ways round the square are equally long, and it’s always the same one.
    let ways = (0..<200).map { _ in town.route(from: town.points[0], to: town.points[2]) }
    precondition(ways.allSatisfy { $0 == ways[0] })
    precondition(map.door(near: Spot(x: 0.98, y: 1)) == .cafe && map.door(near: Spot(x: 0.5, y: 0)) == nil)
}
