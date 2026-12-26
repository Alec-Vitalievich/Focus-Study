import SwiftUI

/// The town as a painted map. Tap a street or a building and your buddy walks there.
struct Town: View {
    @EnvironmentObject private var studio: Studio
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let map = TownMap.town
    @State private var walk: Walk?
    /// The door your buddy is standing at.
    @State private var door: Place?
    @State private var shop = false
    /// The middle of the view, after dragging. Nil follows your buddy.
    @State private var camera: Spot?
    @State private var dragged: Spot?
    @State private var met: Regular?

    /// Above each building, and how it’s introduced.
    private static let signs: [(place: Place, x: Double, y: Double)] = [(.library, 0.25, 0.155), (.hall, 0.75, 0.205), (.cafe, 0.21, 0.545), (.tea, 0.79, 0.565), (.bedroom, 0.25, 1.035)]
    private static let welcomes: [Place: String] = [.library: "Tall shelves and soft lamps.", .hall: "Room for everyone, and a very bony teacher.", .cafe: "Cakes, chatter and a gramophone.",
                                                    .tea: "Garden views and fresh matcha.", .bedroom: "Just how you left it."]
    private var home: Spot { map.outside(studio.data.place) }
    private func me(_ now: Date) -> (spot: Spot, left: Bool, done: Bool) { walk?.at(now) ?? (home, false, true) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Sticker("Town", 35)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Town").font(.round(25, .heavy))
                    Text("Tap where you’d like to walk").font(.round(14)).foregroundStyle(Color.malt)
                }.lineLimit(1).minimumScaleFactor(0.75)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.round(16, .heavy)).frame(width: 40, height: 40).background(Color.edge.opacity(0.65), in: Circle())
                }.accessibilityLabel("Close")
            }.padding(.horizontal, 21).padding(.top, 23).padding(.bottom, 14)
            GeometryReader { geo in streets(geo.size) }.clipped()
                .overlay(alignment: .bottom) { card.padding(.horizontal, 18).padding(.bottom, 22) }
                .ignoresSafeArea(edges: .bottom)
        }
        .foregroundStyle(Color.cocoa).background(Color.paper).tint(.rose).font(.round(16, .semibold)).buttonStyle(Bounce())
        .presentationCornerRadius(32).presentationDragIndicator(.visible)
        // A drag on the map looks around. It shouldn’t close the page.
        .interactiveDismissDisabled()
        .onAppear { if walk == nil { door = studio.data.place } }
        .task(id: walk) {
            guard let walk else { return }
            try? await Task.sleep(for: .seconds(max(0, walk.began.addingTimeInterval(walk.duration).timeIntervalSinceNow)))
            guard !Task.isCancelled, let end = walk.steps.last else { return }
            withAnimation(.snappy) { door = map.door(near: end); shop = map.atShop(end) }
        }
    }
    private func streets(_ size: CGSize) -> some View {
        let width = max(size.width * 1.45, size.height / TownMap.height), height = width * TownMap.height
        return TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion && walk == nil)) { frame in
            let now = frame.date, mine = me(now)
            let corner = self.corner(camera ?? Spot(x: mine.spot.x, y: mine.spot.y - 0.05), width, size)
            ZStack(alignment: .topLeading) {
                ZStack {
                    Picture("Town", width: width, folder: "Scenes")
                    Color.dusk.allowsHitTesting(false)
                    ForEach(walkers(now, mine)) { walker in figure(walker, now, width) }
                    Color.evening.allowsHitTesting(false)
                    ForEach(Town.signs, id: \.place) { sign in
                        label(sign.place.title, here: studio.data.place == sign.place, id: "place-" + sign.place.id) { visit(sign.place) }
                            .position(x: sign.x * width, y: sign.y * width)
                    }
                    label("Town shop", here: false, id: "place-Shop") { go(to: map.points[map.shop ?? 0]) { studio.panel = .shop } }
                        .position(x: 0.76 * width, y: 1.06 * width)
                }
                .frame(width: width, height: height).contentShape(Rectangle())
                .onTapGesture(coordinateSpace: .local) { point in tapped(Spot(x: point.x / width, y: point.y / width)) }
                .offset(x: corner.x, y: corner.y)
            }.frame(width: size.width, height: size.height, alignment: .topLeading)
        }
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 10).onChanged { drag in
            let spot = me(.now).spot
            let start = dragged ?? middle(self.corner(camera ?? Spot(x: spot.x, y: spot.y - 0.05), width, size), width, size)
            if dragged == nil { dragged = start }
            camera = middle(self.corner(Spot(x: start.x - drag.translation.width / width, y: start.y - drag.translation.height / width), width, size), width, size)
        }.onEnded { _ in dragged = nil })
    }
    /// Where the map’s top left corner goes, so that no edge comes into view.
    private func corner(_ look: Spot, _ width: CGFloat, _ size: CGSize) -> CGPoint {
        CGPoint(x: min(0, max(size.width - width, size.width / 2 - look.x * width)),
                y: min(0, max(size.height - width * TownMap.height, size.height / 2 - look.y * width)))
    }
    private func middle(_ corner: CGPoint, _ width: CGFloat, _ size: CGSize) -> Spot {
        Spot(x: (size.width / 2 - corner.x) / width, y: (size.height / 2 - corner.y) / width)
    }

    // MARK: People

    private struct Walker: Identifiable {
        let id: String
        let look: Look
        let spot: Spot
        let left: Bool
        let moving: Bool
        var person: Regular?
    }
    private func walkers(_ now: Date, _ mine: (spot: Spot, left: Bool, done: Bool)) -> [Walker] {
        let clock = reduceMotion ? Date(timeIntervalSinceReferenceDate: 600) : now
        let others = Regular.strolling(at: now).map { person in
            let here = map.stroll(person, at: clock)
            return Walker(id: person.id, look: person.look, spot: here.spot, left: here.left, moving: !reduceMotion, person: person)
        }
        return (others + [Walker(id: "me", look: studio.data.look, spot: mine.spot, left: mine.left, moving: !mine.done)]).sorted { $0.spot.y < $1.spot.y }
    }
    private func figure(_ walker: Walker, _ now: Date, _ width: CGFloat) -> some View {
        let w = width * 0.115, t = now.timeIntervalSinceReferenceDate
        let step = walker.moving ? Int(t * 5) % 4 : 0
        let pose: Pose = !walker.moving ? (met == walker.person && met != nil ? .wave : .stand) : step == 1 ? .stepA : step == 3 ? .stepB : .stand
        let blink = (t + Double(walker.id.count)).truncatingRemainder(dividingBy: 4.3) < 0.15
        return Avatar(look: walker.look, layer: .whole, pose: pose, expression: met != nil && met == walker.person ? .happy : blink ? .blink : .usual, width: w)
            .scaleEffect(x: walker.left ? -1 : 1).offset(y: step % 2 == 1 ? -w * 0.025 : 0)
            .background(alignment: .bottom) { Ellipse().fill(Color.black.opacity(0.13)).frame(width: w * 0.42, height: w * 0.09).offset(y: w * 0.02) }
            .overlay(alignment: .top) {
                if let person = walker.person, met == person {
                    Text(person.hello).font(.round(13)).fixedSize().padding(.horizontal, 11).padding(.vertical, 6)
                        .background(Color.milk, in: Capsule()).overlay(Capsule().strokeBorder(Color.edge)).offset(y: -26)
                }
            }
            .contentShape(Rectangle()).onTapGesture { if let person = walker.person { greet(person) } }
            .allowsHitTesting(walker.person != nil)
            .accessibilityElement(children: .ignore).accessibilityLabel(walker.person?.name ?? "").accessibilityHidden(walker.person == nil)
            .position(x: walker.spot.x * width, y: walker.spot.y * width - w * (Avatar.ratio / 2 - 0.02))
    }
    private func greet(_ person: Regular) {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        withAnimation(.snappy) { met = person }
        Task {
            try? await Task.sleep(for: .seconds(3))
            if met == person { withAnimation(.snappy) { met = nil } }
        }
    }

    // MARK: Walking

    private func label(_ title: String, here: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if here { Image(systemName: "mappin").foregroundStyle(Color.rose).accessibilityHidden(true) }
                Text(title)
            }.font(.round(14, .heavy)).fixedSize().padding(.horizontal, 12).frame(height: 31).floating().frame(minWidth: 44, minHeight: 44)
        }.accessibilityIdentifier(id).accessibilityAddTraits(here ? .isSelected : [])
    }
    private func tapped(_ spot: Spot) {
        // A tap on a building goes to its door.
        for sign in Town.signs {
            let step = map.outside(sign.place)
            if abs(spot.x - step.x) < 0.15, spot.y < step.y, spot.y > sign.y { visit(sign.place); return }
        }
        if let point = map.shop, abs(spot.x - map.points[point].x) < 0.13, spot.y < map.points[point].y, spot.y > 1.07 {
            go(to: map.points[point]) { studio.panel = .shop }
            return
        }
        go(to: spot) {}
    }
    private func visit(_ place: Place) { go(to: map.outside(place)) { enter(place) } }
    /// Walks somewhere, or does what’s there when your buddy has already arrived.
    private func go(to end: Spot, arrived: () -> Void) {
        let now = Date.now, start = me(now)
        withAnimation(.snappy) { camera = nil }
        if start.done && start.spot.distance(to: map.nearest(end).spot) < 0.01 { arrived(); return }
        let steps = map.route(from: start.spot, to: end)
        withAnimation(.snappy) { door = nil; shop = false }
        let whole = Walk(steps: steps, began: now)
        walk = reduceMotion ? Walk(steps: steps, began: now.addingTimeInterval(-whole.duration)) : whole
    }
    private func enter(_ place: Place) {
        studio.data.place = place
        dismiss()
    }
    @ViewBuilder private var card: some View {
        if let door {
            arrival(door.title, Town.welcomes[door] ?? "", button: door == studio.data.place && walk == nil ? "Stay here" : "Go in") { enter(door) }
        } else if shop {
            arrival("Town shop", "\(coinText(studio.data.balance)) to spend.", button: "Go in") { studio.panel = .shop }
        }
    }
    private func arrival(_ title: String, _ line: String, button: String, action: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.round(18, .heavy))
                Text(line).font(.round(14)).foregroundStyle(Color.malt)
            }.lineLimit(2).minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Button(action: action) {
                Text(button).font(.round(16, .heavy)).foregroundStyle(.white).padding(.horizontal, 18).frame(height: 44).background(Color.roseFill, in: Capsule())
            }.fixedSize().accessibilityIdentifier("enter")
        }.padding(.horizontal, 16).padding(.vertical, 13).background(Color.milk, in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.edge, lineWidth: 1.3)).shadow(color: .shade.opacity(0.18), radius: 7, y: 3)
            .frame(maxWidth: 460).transition(.move(edge: .bottom).combined(with: .opacity))
    }
}
