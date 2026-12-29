import SwiftUI

/// What’s outside My Room’s window.
enum Outlook: String, CaseIterable {
    case day, dusk, night, rain
    static var now: Outlook {
        switch Calendar.current.component(.hour, from: .now) {
        case 6..<17: return .day
        case 17..<20: return .dusk
        default: return .night
        }
    }
    var next: Outlook { Outlook.allCases[(Outlook.allCases.firstIndex(of: self)! + 1) % Outlook.allCases.count] }
    var words: String {
        switch self {
        case .day: return "What a lovely day."
        case .dusk: return "The sky’s gone pink."
        case .night: return "Goodnight, town."
        case .rain: return "Perfect weather for studying."
        }
    }
}

/// A whole room, `width` wide and two thirds as tall: the painting, the furniture and everyone in it.
struct RoomScene: View {
    var data: Profile
    let width: CGFloat
    var people: [Int: Regular] = [:]
    var moods: [String: Buddy.Mood] = [:]
    var lit: Set<Item> = []
    var outlook = Outlook.now
    /// How often each thing has been tapped. A change makes it wiggle.
    var taps: [String: Int] = [:]
    var still = false
    var height: CGFloat { width / 1.5 }
    /// Your own buddy’s name among the moods.
    static let me = "me"

    private var doing: Buddy.Doing {
        if data.mode == .rest { return .resting }
        guard data.current?.started != nil else { return .idle }
        return data.sitting.upon ? .reading : .writing
    }
    var body: some View {
        ZStack {
            Picture(data.place.rawValue, color: data.place == .bedroom ? tint(data.wall) : nil, width: width, folder: "Scenes")
            if data.place == .bedroom {
                // The floor is the front two fifths of the room.
                Picture(data.floor.picture, color: tint(data.floorColour), width: width, folder: "Scenes").position(x: width / 2, y: height - width * 533 / 4000)
                Picture("window-" + outlook.rawValue, width: width * 0.26, folder: "Scenes").position(x: width / 2, y: height * 0.265)
            }
            Color.dusk
            RadialGradient(colors: [.lamplight, Color(night: 0xFFB066, opacity: 0)], center: UnitPoint(x: data.sitting.x, y: data.sitting.y - 0.15),
                           startRadius: 0, endRadius: width * 0.4)
            if data.place == .bedroom { bedroom } else { publicRoom }
            Color.evening
        }.frame(width: width, height: height).clipped().accessibilityHidden(true)
    }
    private func tint(_ n: Int) -> UInt32? { n > 0 && Item.tints.indices.contains(n) ? Item.tints[n].color : nil }
    private func put(_ name: String, tap: String? = nil, color: UInt32? = nil, x: Double, base: Double, size: Double, flipped: Bool = false) -> some View {
        let w = width * size, h = w * Painter.shared.ratio(name)
        return Picture(name, color: color, width: w).scaleEffect(x: flipped ? -1 : 1)
            .phaseAnimator([0.0, -5, 5, -2, 0], trigger: taps[tap ?? name] ?? 0) { view, angle in
                view.rotationEffect(.degrees(angle), anchor: name == "chime" ? .top : .bottom)
            } animation: { _ in .easeInOut(duration: 0.11) }
            .position(x: width * x, y: height * base - h / 2)
    }
    private func buddy(_ look: Look, _ layer: Avatar.Layer, _ place: Sitting, id: String, doing: Buddy.Doing, treat: Item?) -> some View {
        let w = width * place.width
        let line: CGFloat = place.upon ? 474.0 / 480 : 438.0 / 480
        return Buddy(look: look, layer: layer, doing: doing, mood: moods[id], treat: treat, seed: Double(id.utf8.reduce(0) { $0 + Int($1) } % 29), still: still, width: w)
            .position(x: width * place.x, y: height * place.y + w * Avatar.ratio * (0.5 - line))
    }

    // MARK: Out in town

    private enum Piece: Identifiable {
        case sight(Sight), table(Int, Double)
        var id: String { switch self { case .sight(let s): return s.id; case .table(let n, _): return "table\(n)" } }
        var y: Double { switch self { case .sight(let s): return s.spot.y; case .table(_, let y): return y } }
    }
    private var publicRoom: some View {
        let tables = data.place.tables.enumerated().map { Piece.table($0.offset, $0.element.y) }
        let sights = data.place.sights.filter { $0.picture != nil }.map(Piece.sight)
        return ForEach((sights + tables).sorted { $0.y < $1.y }) { piece in
            switch piece {
            case .sight(let sight): put(sight.picture ?? "", tap: sight.id, x: sight.spot.x, base: sight.spot.y, size: sight.width)
            case .table(let n, _): table(n)
            }
        }
    }
    private func table(_ n: Int) -> some View {
        let place = data.place, table = place.tables[n], key = place.rawValue.lowercased()
        let chairs = place.seats.filter { $0.table == n }
        return ZStack {
            ForEach(chairs) { seat in
                let at = place.sitting(at: seat), w = width * at.width
                Picture("chair-" + key, width: w).position(x: width * at.x, y: height * at.y + w * Avatar.ratio * (0.5 - 438.0 / 480))
                if let (id, look, _, _) = person(seat.id) { buddy(look, .body, at, id: id, doing: doing(seat.id), treat: nil) }
            }
            put("table-" + key, x: table.x, base: table.y, size: table.width)
            ForEach(chairs) { seat in
                if let (id, look, doing, treat) = person(seat.id) {
                    let at = place.sitting(at: seat), w = width * at.width * 0.42
                    if doing != .resting || treat == nil {
                        Picture("notebook", width: w).position(x: width * at.x, y: height * at.y + w * 0.06)
                    }
                    buddy(look, .front, at, id: id, doing: doing, treat: treat)
                }
            }
        }
    }
    private func doing(_ seat: Int) -> Buddy.Doing { person(seat)?.2 ?? .idle }
    private func person(_ seat: Int) -> (String, Look, Buddy.Doing, Item?)? {
        if seat == data.seat { return (RoomScene.me, data.look, doing, data.treat) }
        guard let someone = people[seat] else { return nil }
        // Everyone breaks when you do.
        let snacks: [Item?] = [.matcha, nil, .dango, .taiyaki, nil, .berryMilk, .onigiri]
        return (someone.id, someone.look, data.mode == .rest ? .resting : .writing, snacks[seat % snacks.count])
    }

    // MARK: My Room

    private enum Bit: Identifiable {
        case thing(Placed), body, front, whole
        var id: String { switch self { case .thing(let t): return t.item.id; case .body: return "body"; case .front: return "front"; case .whole: return "whole" } }
    }
    private var bits: [Bit] {
        guard let home = data.homeSeat else { return data.paintingOrder.map(Bit.thing) + [.whole] }
        var list = [Bit]()
        var waiting: Bit?
        for thing in data.paintingOrder {
            if let next = waiting, thing.on != home.item { list.append(next); waiting = nil }
            if thing.item == home.item && home.item.perch == .behind { list.append(.body) }
            list.append(.thing(thing))
            if thing.item == home.item { waiting = home.item.perch == .behind ? .front : .whole }
        }
        if let waiting { list.append(waiting) }
        return list
    }
    private var bedroom: some View {
        let at = data.sitting
        return ForEach(bits) { bit in
            switch bit {
            case .thing(let thing): furniture(thing)
            case .body: buddy(data.look, .body, at, id: RoomScene.me, doing: doing, treat: data.treat)
            case .front:
                let w = width * at.width * 0.42
                if doing != .resting { Picture("notebook", width: w).position(x: width * at.x, y: height * at.y + w * 0.06) }
                buddy(data.look, .front, at, id: RoomScene.me, doing: doing, treat: data.treat)
            case .whole: buddy(data.look, .whole, at, id: RoomScene.me, doing: doing, treat: data.treat)
            }
        }
    }
    @ViewBuilder private func furniture(_ thing: Placed) -> some View {
        let (spot, scale) = data.standing(thing), size = thing.item.width * scale
        put(thing.picture, tap: thing.item.id, color: tint(data.paint[thing.item.id] ?? 0), x: spot.x, base: spot.y, size: size, flipped: thing.flipped == true)
        if lit.contains(thing.item) {
            let glow = width * size * 2.2
            RadialGradient(colors: [Color(hex: 0xFFE39A).opacity(0.75), Color(hex: 0xFFD98C).opacity(0)], center: .center, startRadius: 0, endRadius: glow / 2)
                .frame(width: glow, height: glow).position(x: width * spot.x, y: height * spot.y - width * size * Painter.shared.ratio(thing.picture) * 0.62)
        }
    }
}

/// The room on the home screen. Drag to look around, pinch to zoom, and tap people, seats and things.
struct Room: View {
    var data: Profile
    /// Space at the top and bottom that buttons cover.
    var top: CGFloat = 0
    var bottom: CGFloat = 0
    var sit: (Int) -> Void
    var music: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var zoom = 1.2
    @State private var pinching = 1.0
    /// The middle of the view in the room. Nil follows your buddy.
    @State private var camera: Spot?
    @State private var dragged: Spot?
    @State private var moods: [String: Buddy.Mood] = [:]
    @State private var lit: Set<Item> = []
    @State private var outlook = Outlook.now
    @State private var taps: [String: Int] = [:]
    @State private var talk: Talk?
    @State private var hour = Date.now

    private struct Talk: Equatable {
        var id = UUID()
        var name: String
        var line: String
        var spot: Spot
        var person: Regular?
        /// Where they sit.
        var at: Sitting?
    }
    private var people: [Int: Regular] { data.place == .bedroom ? [:] : Regular.seated(in: data.place, at: hour, mine: data.seat) }
    private var still: Bool { reduceMotion || phase != .active }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let scale = min(2.4, max(1, zoom * pinching))
            let width = max(h * 1.5, w) * scale, height = width / 1.5
            let origin = corner(width, height, w, h)
            ZStack(alignment: .topLeading) {
                RoomScene(data: data, width: width, people: people, moods: moods, lit: lit, outlook: outlook, taps: taps, still: still)
                    .contentShape(Rectangle()).onTapGesture { withAnimation(.snappy) { talk = nil } }
                    .overlay { targets(width, height, lowest: h - bottom - 4 - origin.y) }
                    .offset(x: origin.x, y: origin.y)
                if !still && data.petals {
                    Floating(drift: data.drifts.contains(data.drift) ? data.drift : .petals).allowsHitTesting(false)
                }
                if let talk {
                    bubble(talk).fixedSize(horizontal: false, vertical: true).frame(width: min(250, w - 40))
                        .position(place(talk, width, height, origin, w, h))
                        .transition(.scale(scale: 0.8).combined(with: .opacity)).id(talk.id)
                }
            }
            .frame(width: w, height: h, alignment: .topLeading).clipped().contentShape(Rectangle())
            .simultaneousGesture(DragGesture(minimumDistance: 10).onChanged { drag in
                let start = dragged ?? Spot(x: (w / 2 - origin.x) / width, y: ((h + top - bottom) / 2 - origin.y) / height)
                if dragged == nil { dragged = start }
                camera = Spot(x: start.x - drag.translation.width / width, y: start.y - drag.translation.height / height)
            }.onEnded { _ in dragged = nil })
            .simultaneousGesture(MagnifyGesture().onChanged { pinching = $0.magnification }.onEnded { _ in
                zoom = min(2.4, max(1, zoom * pinching))
                pinching = 1
            })
        }
        .onChange(of: data.place) { (talk, camera, moods) = (nil, nil, [:]) }
        .onChange(of: data.seat) { withAnimation(.snappy) { (talk, camera) = (nil, nil) } }
        // What was said before the timer started or stopped no longer fits.
        .onChange(of: data.current?.id) {
            withAnimation(.snappy) { talk = nil }
            announce()
        }
        .onChange(of: phase) { hour = .now; outlook = .now }
        .task(id: talk?.id) {
            guard talk != nil else { return }
            try? await Task.sleep(for: .seconds(6))
            if !Task.isCancelled { withAnimation(.snappy) { talk = nil } }
        }
        .task {
            // People move around every two hours.
            while !Task.isCancelled { try? await Task.sleep(for: .seconds(60)); hour = .now }
        }
    }
    /// Beside what was tapped, where it covers the least of your buddy’s face and of whoever is talking.
    /// Never under the buttons or the place name, which would take the taps.
    private func place(_ talk: Talk, _ width: CGFloat, _ height: CGFloat, _ origin: CGPoint, _ w: CGFloat, _ h: CGFloat) -> CGPoint {
        let half: CGFloat = talk.person == nil ? 38 : 60, wide: CGFloat = min(250, w - 40) / 2
        let highest: CGFloat = top + half, lowest: CGFloat = max(highest, h - bottom - half + 4)
        let mine: CGRect = face(data.sitting, width, height, origin)
        let faces: [CGRect] = [mine] + (talk.at.map { [face($0, width, height, origin)] } ?? [])
        let wish = CGPoint(x: origin.x + talk.spot.x * width, y: origin.y + talk.spot.y * height - half + 8)
        let xs: [CGFloat] = [min(w - wide - 10, max(wide + 10, wish.x)), wide + 10, w - wide - 10]
        let ys: [CGFloat] = [wish.y, highest, lowest] + faces.flatMap { [$0.minY - half - 4, $0.maxY + half + 4] }
        var best = CGPoint(x: xs[0], y: highest), least = CGFloat.infinity
        for x in xs {
            for y in ys.map({ min(lowest, max(highest, $0)) }) {
                let bubble = CGRect(x: x - wide, y: y - half, width: wide * 2, height: half * 2)
                var cost: CGFloat = (abs(x - wish.x) + abs(y - wish.y)) / 2000
                for face in faces {
                    let hidden = bubble.intersection(face)
                    if !hidden.isNull { cost += hidden.width * hidden.height / (face.width * face.height) }
                }
                if cost < least { (best, least) = (CGPoint(x: x, y: y), cost) }
            }
        }
        return best
    }
    /// Someone’s head on the screen.
    private func face(_ at: Sitting, _ width: CGFloat, _ height: CGFloat, _ origin: CGPoint) -> CGRect {
        let size: CGFloat = at.width * width
        let up: CGFloat = origin.y + at.y * height - size * (at.upon ? 1.15 : 1.02)
        return CGRect(x: origin.x + at.x * width - size * 0.36, y: up, width: size * 0.72, height: size * 0.76)
    }
    /// Where the room’s top left corner goes, so that no edge comes into view.
    private func corner(_ width: CGFloat, _ height: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPoint {
        let mine = data.sitting
        let look = camera ?? Spot(x: mine.x, y: mine.y - mine.width * 0.62)
        return CGPoint(x: min(0, max(w - width, w / 2 - look.x * width)), y: min(0, max(h - height, (h + top - bottom) / 2 - look.y * height)))
    }

    // MARK: Things to tap

    @ViewBuilder private func targets(_ width: CGFloat, _ height: CGFloat, lowest: CGFloat) -> some View {
        ZStack {
            if data.place == .bedroom {
                spotButton("Window", id: "window", x: 0.5 * width, y: 0.265 * height, w: 0.26 * width, h: 0.32 * height) {
                    withAnimation(.easeInOut) { outlook = outlook.next }
                    say("Window", outlook.words, Spot(x: 0.5, y: 0.16))
                }
                ForEach(data.paintingOrder) { thing in
                    let (spot, scale) = data.standing(thing), size = thing.item.width * scale, tall = size * Painter.shared.ratio(thing.picture) * 1.5
                    if thing.item.zone != .rug {
                        spotButton(thing.item.details.name, id: "thing-" + thing.item.id, x: spot.x * width, y: (spot.y - tall / 2) * height, w: size * width, h: tall * height) { tapped(thing.item) }
                    }
                }
            } else {
                ForEach(data.place.sights) { sight in
                    let tall = sight.picture.map { sight.width * Painter.shared.ratio($0) * 1.5 } ?? sight.height
                    spotButton(sight.name, id: "sight-" + sight.id, x: sight.spot.x * width, y: (sight.spot.y - tall / 2) * height, w: sight.width * width, h: tall * height) { tapped(sight, tall) }
                }
                ForEach(data.place.seats) { seat in
                    let at = data.place.sitting(at: seat)
                    if let someone = people[seat.id] {
                        head(someone.name, id: "person-" + someone.id, at, width, height) { greet(someone, at) }
                    } else if seat.id != data.seat && data.current == nil {
                        // Chairs at the bottom edge keep their button above the place name.
                        let usual: CGFloat = at.y * height - at.width * width * 0.34, over: CGFloat = usual - lowest + 16
                        let y: CGFloat = over >= 0 && over < 60 ? lowest - 16 : usual
                        Button { sit(seat.id) } label: {
                            Label("Sit", systemImage: "plus").font(.round(at.width > 0.14 ? 14 : 12, .heavy)).foregroundStyle(Color.rose)
                                .padding(.horizontal, 10).frame(height: at.width > 0.14 ? 30 : 25).floating().frame(minWidth: 44, minHeight: 44)
                        }.accessibilityLabel("Sit in seat \(seat.id + 1)").accessibilityIdentifier("seat-\(seat.id)")
                            .position(x: at.x * width, y: y)
                            // Above the heads in the front row, which would take the tap.
                            .zIndex(1)
                    }
                }
            }
            head("Say hello to \(data.name)", id: "me", data.sitting, width, height, action: giggle)
        }.frame(width: width, height: height)
    }
    /// The middle and the size are in points, inside the whole room.
    private func spotButton(_ name: String, id: String, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) { Color.clear.frame(width: max(36, w), height: max(36, h)).contentShape(Rectangle()) }
            .accessibilityLabel(name).accessibilityIdentifier(id).position(x: x, y: y)
    }
    private func head(_ name: String, id: String, _ at: Sitting, _ width: CGFloat, _ height: CGFloat, action: @escaping () -> Void) -> some View {
        let w = at.width * width
        return Button(action: action) { Color.clear.frame(width: w * 0.8, height: w * 0.95).contentShape(Ellipse()) }
            .accessibilityLabel(name).accessibilityIdentifier(id).position(x: at.x * width, y: at.y * height - w * (at.upon ? 0.68 : 0.58))
    }

    private func say(_ name: String, _ line: String, _ spot: Spot, _ person: Regular? = nil, at: Sitting? = nil) {
        withAnimation(.snappy) { talk = Talk(name: name, line: line, spot: spot, person: person, at: at) }
    }
    private func tapped(_ item: Item) {
        taps[item.id, default: 0] += 1
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        if item == .musicBox {
            say(item.details.name, data.music ? "Shh. Quiet time." : "A little ballet to study by.", above(item))
            music()
        } else if let line = item.line { say(item.details.name, line, above(item)) }
        guard item.glows else { return }
        withAnimation(.easeInOut) { if lit.contains(item) { lit.remove(item) } else { lit.insert(item) } }
    }
    private func above(_ item: Item) -> Spot {
        guard let thing = data.placed(item) else { return Spot(x: 0.5, y: 0.5) }
        let (spot, scale) = data.standing(thing)
        return Spot(x: spot.x, y: spot.y - item.width * scale * Painter.shared.ratio(thing.picture) * 1.5)
    }
    /// Your buddy says where to start, and when one round turns into the next.
    private func announce() {
        guard let run = data.current, let started = run.started, Date.now.timeIntervalSince(started) < 5 else { return }
        let line: String
        if let rounds = run.rounds, run.mode == .rest { line = "Round \(rounds.number) done! Let’s rest a little." }
        else if let rounds = run.rounds, rounds.number > 1 { line = "Round \(rounds.number) of \(rounds.count). Here we go!" }
        else if run.mode == .focus, let note = data.subject.note { line = "Start here: " + note }
        else { return }
        let at = data.sitting
        say(data.name.isEmpty ? "Your buddy" : data.name, line, Spot(x: at.x, y: at.y - at.width * 1.5))
    }
    /// Your buddy waves or cheers when you tap them.
    private func giggle() {
        let turn = taps[RoomScene.me, default: 0]
        taps[RoomScene.me] = turn + 1
        var lines: [String]
        if data.mode == .rest { lines = ["Mmm, this is nice.", "Stretch with me!", "Five more sips.", "Wiggle those toes."] }
        else if data.current == nil { lines = ["Hi! Where shall we start?", "One little page first?", "Hee hee, that tickles!", "I sharpened the pencils."] }
        else { lines = ["We’re doing so well.", "Ooh, a good bit!", "Back to it, study buddy!", "Hee hee. Focus!"] }
        if data.mode == .focus && data.current == nil {
            if let note = data.subject.note { lines.insert("Next up: " + note, at: 0) }
            if let exam = data.nextExam(at: .now), exam.daysLeft(at: .now) <= 14 { lines.insert("\(exam.name) \(countdownText(exam.daysLeft(at: .now))). Little and often!", at: 1) }
        }
        let mood: Buddy.Mood = turn % 2 == 0 ? .wave : .cheer
        moods[RoomScene.me] = mood
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        let at = data.sitting
        say(data.name.isEmpty ? "Your buddy" : data.name, lines[turn % lines.count], Spot(x: at.x, y: at.y - at.width * 1.5))
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            if taps[RoomScene.me] == turn + 1 { moods[RoomScene.me] = nil }
        }
    }
    private func tapped(_ sight: Sight, _ tall: Double) {
        let turn = taps[sight.id, default: 0]
        taps[sight.id] = turn + 1
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        var line = sight.lines[turn % sight.lines.count]
        if sight.kind == .tip { line = sight.lines.randomElement() ?? line }
        if sight.kind == .music { line = sight.lines[data.music ? 1 : 0]; music() }
        say(sight.name, line, Spot(x: sight.spot.x, y: sight.spot.y - tall))
    }
    private func greet(_ person: Regular, _ at: Sitting) {
        say(person.name, data.mode == .rest ? person.resting : data.current == nil ? person.hello : person.working,
            Spot(x: at.x, y: at.y - at.width * 1.4), person, at: at)
    }
    private func act(_ mood: Buddy.Mood, _ line: String, to person: Regular, _ talk: Talk) {
        moods[person.id] = mood
        if mood == .wave || mood == .cheer { moods[RoomScene.me] = mood }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        self.talk = Talk(name: person.name, line: line, spot: talk.spot, person: nil, at: talk.at)
        Task {
            try? await Task.sleep(for: .seconds(4))
            if moods[person.id] == mood { moods[person.id] = nil }
            if moods[RoomScene.me] == mood { moods[RoomScene.me] = nil }
        }
    }
    /// A treat you own, to share.
    private var sharing: Item? { data.treat.flatMap { $0 == .nap ? nil : $0 } ?? Item.allCases.first { $0.kind == .treat && $0 != .nap && data.owned.contains($0) } }

    private func bubble(_ talk: Talk) -> some View {
        VStack(spacing: 7) {
            HStack(spacing: 6) {
                Text(talk.name).font(.round(15, .heavy)).foregroundStyle(Color.rose)
                if let person = talk.person, let met = data.met[person.id] {
                    Text(met == 1 ? "1 session together" : "\(met) sessions together").font(.round(12)).foregroundStyle(Color.malt)
                }
            }
            Text(talk.line).font(.round(15)).multilineTextAlignment(.center)
            if let person = talk.person {
                HStack(spacing: 8) {
                    action("Wave", "hand.wave.fill") { act(.wave, "\(person.name) waves back!", to: person, talk) }
                    action("Cheer", "heart.fill") { act(.cheer, "Thank you! You too!", to: person, talk) }
                    if let sharing { action("Share", "gift.fill") { act(.snack(sharing), "\(sharing.details.name)? For me? Yum!", to: person, talk) } }
                }
            }
        }.lineLimit(4).minimumScaleFactor(0.8).padding(.horizontal, 14).padding(.vertical, 11).frame(maxWidth: 250)
            .background(Color.milk, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.edge, lineWidth: 1.5))
            .shadow(color: .shade.opacity(0.2), radius: 5, y: 3).accessibilityElement(children: .contain).accessibilityIdentifier("bubble")
    }
    private func action(_ title: String, _ symbol: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Label(title, systemImage: symbol).font(.round(12, .heavy)).labelStyle(.titleAndIcon).foregroundStyle(Color.rose)
                .padding(.horizontal, 9).frame(height: 32).background(Color.blush, in: Capsule()).frame(minHeight: 40)
        }
    }
}

private struct Floating: View {
    let drift: Drift
    var body: some View {
        switch drift {
        case .petals: FallingPetals()
        case .snow: scene(draw: snow)
        case .leaves: scene(draw: leaves)
        case .butterflies: scene(draw: butterflies)
        case .fireflies: scene(draw: fireflies)
        }
    }
    private func scene(draw: @escaping (GraphicsContext, CGSize, Double) -> Void) -> some View {
        TimelineView(.animation(minimumInterval: 1/24)) { frame in
            Canvas { ctx, size in
                draw(ctx, size, frame.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10080))
            }.accessibilityHidden(true)
        }
    }
    private func part(_ v: Double) -> Double { v - v.rounded(.down) }

    private func snow(_ ctx: GraphicsContext, _ size: CGSize, _ t: Double) {
        for i in 1...34 {
            let v = Double(i), u = part(t / (9 + Double(i % 7)) + 0.61 * v)
            let r = 1.6 + 0.8 * Double(i % 4)
            let x = size.width * (part(0.37 * v) + sin(5 * u + v) * 0.05)
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: u * size.height * 1.08 - 8 - r, width: 2 * r, height: 2 * r)),
                     with: .color(.white.opacity(i % 3 == 0 ? 0.65 : 0.92)))
        }
    }
    private func leaves(_ ctx: GraphicsContext, _ size: CGSize, _ t: Double) {
        let colors: [UInt32] = [0xE98A45, 0xD8623F, 0xF2B750, 0xC4553F]
        for i in 1...12 {
            let v = Double(i), u = part(t / (9 + Double(i % 5)) + 0.61 * v)
            var copy = ctx
            copy.translateBy(x: size.width * (part(0.37 * v) + sin(7 * u + v) * 0.1), y: u * size.height * 1.12 - 12)
            copy.rotate(by: .radians(sin(8 * u + v) * 1.6 + v))
            let s = 0.85 + 0.13 * Double(i % 4)
            copy.scaleBy(x: s, y: s * (0.65 + 0.35 * cos(u * 11)))
            var leaf = Path()
            leaf.move(to: CGPoint(x: -10, y: 0))
            leaf.addQuadCurve(to: CGPoint(x: 10, y: 0), control: CGPoint(x: -1, y: -11))
            leaf.addQuadCurve(to: CGPoint(x: -10, y: 0), control: CGPoint(x: -1, y: 11))
            copy.fill(leaf, with: .color(Color(hex: colors[i % 4]).opacity(0.95)))
            var vein = Path()
            vein.move(to: CGPoint(x: -13, y: 0))
            vein.addLine(to: CGPoint(x: 6, y: 0))
            copy.stroke(vein, with: .color(Color(hex: 0x8C4A2C).opacity(0.7)), lineWidth: 1)
        }
    }
    private func butterflies(_ ctx: GraphicsContext, _ size: CGSize, _ t: Double) {
        let colors: [UInt32] = [0xFFB4CD, 0xFFD98C, 0xB6DCF4, 0xD9C2F0, 0xFFC7A8]
        for i in 1...5 {
            let v = Double(i)
            var copy = ctx
            copy.translateBy(x: size.width * (0.5 + 0.44 * sin(t * (0.09 + 0.012 * v) + 2.1 * v)),
                             y: size.height * (0.36 + 0.24 * sin(t * 0.17 + 1.7 * v) + 0.02 * sin(t * 2.3 + v)))
            copy.rotate(by: .radians(0.35 * sin(t * 0.6 + v)))
            let flap = 0.35 + 0.65 * abs(sin(t * 5 + v))
            for side in [-1.0, 1.0] {
                var wing = copy
                wing.scaleBy(x: side * flap, y: 1)
                let upper = Path(ellipseIn: CGRect(x: 0.5, y: -9, width: 11, height: 10))
                let lower = Path(ellipseIn: CGRect(x: 0.5, y: -0.5, width: 8, height: 8))
                for shape in [lower, upper] {
                    wing.fill(shape, with: .color(Color(hex: colors[i - 1])))
                    wing.stroke(shape, with: .color(.white.opacity(0.85)), lineWidth: 1)
                }
            }
            copy.fill(Path(roundedRect: CGRect(x: -1, y: -6, width: 2, height: 12), cornerRadius: 1), with: .color(Color(hex: 0x763E31)))
        }
    }
    private func fireflies(_ ctx: GraphicsContext, _ size: CGSize, _ t: Double) {
        for i in 1...16 {
            let v = Double(i)
            let x = size.width * (part(0.37 * v) + 0.05 * sin(t * 0.31 + v)), y = size.height * (0.12 + 0.72 * part(0.61 * v) + 0.04 * sin(t * 0.43 + 2 * v))
            let light = pow(0.5 + 0.5 * sin(t * (0.9 + 0.07 * Double(i % 5)) + 1.9 * v), 2)
            for (r, strength) in [(9.0, 0.28), (5, 0.4), (2.2, 1)] {
                ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                         with: .color(Color(hex: r < 3 ? 0xFFFBE0 : 0xFFE27A).opacity(strength * (0.12 + 0.88 * light))))
            }
        }
    }
}

private struct FallingPetals: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1/24)) { frame in
            Canvas { ctx, size in
                let t = frame.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10080)
                for i in 1...13 {
                    let v = Double(i), period = 8.0 + Double(i % 5)
                    let u = (t / period + 0.61 * v).truncatingRemainder(dividingBy: 1)
                    var copy = ctx
                    let x = size.width * ((0.37 * v).truncatingRemainder(dividingBy: 1) + sin(8*u + v) * 0.08)
                    let y = u * size.height * 1.12 - 10
                    copy.translateBy(x: x, y: y)
                    copy.rotate(by: .radians(sin(10*u+v)*2 + v))
                    let s = 0.75 + 0.12 * Double(i % 4)
                    copy.scaleBy(x: s, y: s * (0.6 + 0.4 * cos(u * 13)))
                    var path = Path()
                    path.move(to: CGPoint(x: -7, y: 0))
                    path.addQuadCurve(to: CGPoint(x: 7, y: 0), control: CGPoint(x: -1,y: -9))
                    path.addQuadCurve(to: CGPoint(x: -7, y: 0), control: CGPoint(x: 4,y: 8))
                    copy.fill(path, with: .color(Color(hex: i % 2 == 0 ? 0xFFB4CD : 0xFFE0E8).opacity(0.96)))
                    copy.stroke(path, with: .color(Color.white.opacity(0.75)), lineWidth: 0.7)
                }
            }.accessibilityHidden(true)
        }
    }
}
