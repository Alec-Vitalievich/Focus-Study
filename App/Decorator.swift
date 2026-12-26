import SwiftUI

/// My Room, with everything in it ready to be dragged somewhere else.
struct Decorator: View {
    @EnvironmentObject private var studio: Studio
    @Environment(\.dismiss) private var dismiss
    @State private var draft = Profile()
    @State private var selected: Item?
    /// Where the finger took hold, counted from the thing’s own spot.
    @State private var hold: Spot?
    @State private var tab = 0
    @State private var shopping = false
    private static let space = "room"

    private var changed: Bool {
        let now = studio.data
        return draft.decor != now.decor || draft.paint != now.paint || draft.wall != now.wall || draft.floor != now.floor || draft.floorColour != now.floorColour || draft.roomSeat != now.roomSeat
    }
    var body: some View {
        Page(title: "Decorate", icon: "petal", unsaved: changed, pinned: AnyView(room)) {
            if let selected { controls(selected) } else { Hint("Drag anything to move it. Tap it to change its colour.") }
            PickerBar(labels: ["Furniture", "Desk", "Floor", "Walls"], index: $tab)
            switch tab {
            case 0: tray { $0.zone == .floor }
            case 1: tray { $0.zone == .small && $0.kind == .desktop }
            case 2:
                floors
                Tints(title: "Floor colour", chosen: draft.floorColour) { draft.floorColour = $0 }
                Text("Rugs").font(.round(18, .heavy))
                tray { $0.zone == .rug }
            default:
                Tints(title: "Wall colour", chosen: draft.wall) { draft.wall = $0 }
                Text("On the wall").font(.round(18, .heavy))
                tray { $0.zone == .wall }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Action(title: "Save room", symbol: "checkmark") {
                var next = studio.data
                (next.decor, next.paint, next.wall, next.roomSeat, next.place) = (draft.decor, draft.paint, draft.wall, draft.roomSeat, .bedroom)
                (next.floor, next.floorColour) = (draft.floor, draft.floorColour)
                studio.data = next
                dismiss()
            }.padding(.horizontal, 21).padding(.vertical, 10).background(Color.paper)
        }
        .onAppear {
            draft = studio.data
            draft.place = .bedroom
        }
        .sheet(isPresented: $shopping, onDismiss: {
            // New things join the ones to choose from. Nothing being moved is lost.
            draft.owned = studio.data.owned
            draft.balance = studio.data.balance
        }) { Shop(tab: tab == 1 ? 0 : 1, purchasingOnly: true, room: draft) }
    }

    // MARK: The room

    private var room: some View {
        GeometryReader { geo in
            let width = geo.size.width, height = width / 1.5
            RoomScene(data: draft, width: width, still: true)
                .overlay {
                    if let selected, let box = frame(selected) {
                        RoundedRectangle(cornerRadius: 10).strokeBorder(Color.white, style: StrokeStyle(lineWidth: 2.5, dash: [7, 5]))
                            .shadow(color: .black.opacity(0.45), radius: 2)
                            .frame(width: max(30, box.width * width + 10), height: max(30, box.height * height + 10))
                            .position(x: box.midX * width, y: box.midY * height).allowsHitTesting(false)
                    }
                }
                .overlay {
                    // Each thing can be found by VoiceOver. Touches go to the drag below.
                    ForEach(draft.paintingOrder) { thing in
                        if let box = frame(thing.item) {
                            Color.clear.frame(width: box.width * width, height: box.height * height).contentShape(Rectangle())
                                .accessibilityElement().accessibilityLabel(thing.item.details.name).accessibilityIdentifier("placed-" + thing.item.id)
                                .accessibilityAddTraits(selected == thing.item ? [.isButton, .isSelected] : .isButton)
                                .accessibilityAction { selected = thing.item }
                                .accessibilityAdjustableAction { nudge(thing.item, $0 == .increment ? 0.05 : -0.05) }
                                .position(x: box.midX * width, y: box.midY * height)
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(Decorator.space)).onChanged { drag in
                    let start = Spot(x: drag.startLocation.x / width, y: drag.startLocation.y / height)
                    if hold == nil {
                        withAnimation(.snappy(duration: 0.2)) { selected = thing(at: start, reach: 14 / width) }
                        guard let selected, let thing = draft.placed(selected) else { hold = Spot(x: 0, y: 0); return }
                        let spot = draft.standing(thing).spot
                        hold = Spot(x: spot.x - start.x, y: spot.y - start.y)
                    }
                    guard let selected, let hold, hypot(drag.translation.width, drag.translation.height) > 5 else { return }
                    draft.place(selected, at: Spot(x: drag.location.x / width + hold.x, y: drag.location.y / height + hold.y))
                }.onEnded { drag in
                    if selected != nil, hypot(drag.translation.width, drag.translation.height) > 5 { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
                    hold = nil
                })
        }.aspectRatio(1.5, contentMode: .fit).coordinateSpace(name: Decorator.space)
    }
    /// Where something is painted, in room widths and heights.
    private func frame(_ item: Item) -> CGRect? {
        guard let thing = draft.placed(item) else { return nil }
        let (spot, scale) = draft.standing(thing), w = item.width * scale, h = w * Painter.shared.ratio(thing.picture) * 1.5
        return CGRect(x: spot.x - w / 2, y: spot.y - h, width: w, height: h)
    }
    /// The thing in front at a touch. The one already chosen is easiest to take hold of again.
    private func thing(at spot: Spot, reach: Double) -> Item? {
        let point = CGPoint(x: spot.x, y: spot.y)
        func touches(_ item: Item, _ reach: Double) -> Bool { frame(item)?.insetBy(dx: -reach, dy: -reach * 1.5).contains(point) == true }
        if let selected, touches(selected, 0) { return selected }
        let front = Array(draft.paintingOrder.reversed()).map(\.item)
        return front.first { touches($0, 0) } ?? front.first { touches($0, reach) }
    }
    private func nudge(_ item: Item, _ change: Double) {
        guard let thing = draft.placed(item) else { return }
        let spot = draft.standing(thing).spot
        draft.place(item, at: Spot(x: spot.x + change, y: spot.y))
    }

    // MARK: Choices

    private func controls(_ item: Item) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(item.details.name).font(.round(18, .heavy))
            HStack(spacing: 8) {
                button("Flip", "arrow.left.and.right.righttriangle.left.righttriangle.right") {
                    change(item) { $0.flipped = $0.flipped == true ? nil : true }
                }
                if item.perch != nil { button("Sit here", "figure.seated.side", on: draft.homeSeat?.item == item) { draft.roomSeat = item } }
                button("Put away", "archivebox") {
                    withAnimation(.snappy) { draft.putAway(item); selected = nil }
                }
            }
            if !item.styles.isEmpty { Styles(item: item, color: Item.tint(draft.paint[item.id]), chosen: draft.placed(item)?.style) { style in change(item) { $0.style = style } } }
            if item.canRecolour { Tints(title: "Colour", chosen: draft.paint[item.id] ?? 0) { draft.paint[item.id] = $0 == 0 ? nil : $0 } }
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).tile()
    }
    private func change(_ item: Item, _ edit: (inout Placed) -> Void) {
        guard let n = draft.decor.firstIndex(where: { $0.item == item }) else { return }
        edit(&draft.decor[n])
    }
    private func button(_ title: String, _ symbol: String, on: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: on ? "checkmark" : symbol).font(.round(14)).lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 6).frame(maxWidth: .infinity).frame(height: 44).tile(on, radius: 14)
        }.accessibilityAddTraits(on ? .isSelected : [])
    }
    private var floors: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
            ForEach(Floor.allCases) { floor in
                let on = draft.floor == floor
                Button { withAnimation(.snappy) { draft.floor = floor } } label: {
                    VStack(spacing: 5) {
                        // The picture is wider than the tile, so it must not decide how wide the tile is.
                        Color.clear.frame(height: 50)
                            .overlay { Picture(floor.picture, color: Item.tint(draft.floorColour), width: 210, folder: "Scenes") }
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        Text(floor.title).font(.round(13)).lineLimit(1).minimumScaleFactor(0.7)
                    }.padding(7).tile(on, radius: 16)
                }.accessibilityLabel(floor.title).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier(floor.picture)
            }
        }
    }
    private func tray(_ wanted: @escaping (Item) -> Bool) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
            ForEach(Item.allCases.filter { [.furniture, .desktop].contains($0.kind) && wanted($0) && draft.owned.contains($0) }) { item in
                let on = draft.placed(item) != nil
                Button {
                    withAnimation(.snappy) { draft.bringHome(item); selected = item }
                } label: {
                    Picture(item.id, color: Item.tint(draft.paint[item.id]), width: 64).frame(height: 66).frame(maxWidth: .infinity).padding(.vertical, 8).tile(selected == item)
                        .overlay(alignment: .topTrailing) {
                            if on { Image(systemName: "checkmark.circle.fill").font(.round(15)).foregroundStyle(Color.sea).padding(7) }
                        }
                }.accessibilityLabel(item.details.name).accessibilityValue(on ? "In the room" : "").accessibilityIdentifier("tray-" + item.id)
            }
            Button { shopping = true } label: {
                VStack { Sticker("Shop", 38); Text("Shop").font(.round(14)) }.frame(maxWidth: .infinity).frame(height: 82).tile()
            }
        }
    }
}

extension Item {
    /// The colour at a position in `tints`. Nil is the way something was painted.
    static func tint(_ n: Int?) -> UInt32? { n.flatMap { $0 > 0 && tints.indices.contains($0) ? tints[$0].color : nil } }
}

/// The colours that furniture, floors and walls come in.
struct Tints: View {
    let title: String
    let chosen: Int
    var pick: (Int) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.round(15)).foregroundStyle(Color.malt)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 2)], spacing: 2) {
                ForEach(Item.tints.indices, id: \.self) { n in
                    Button { pick(n) } label: { Swatch(color: n == 0 ? nil : Item.tints[n].color, on: n == chosen) }
                        .accessibilityLabel(Item.tints[n].name).accessibilityAddTraits(n == chosen ? .isSelected : [])
                }
            }
        }
    }
}

/// The patterns that something comes in.
struct Styles: View {
    let item: Item
    var color: UInt32?
    let chosen: String?
    var pick: (String?) -> Void
    var body: some View {
        HStack(spacing: 8) {
            ForEach(item.styles, id: \.name) { style in
                let on = chosen == style.id
                Button { pick(style.id) } label: {
                    VStack(spacing: 3) {
                        Picture(style.id.map { "\(item.id)-\($0)" } ?? item.id, color: color, width: item.zone == .wall ? 44 : 62)
                        Text(style.name).font(.round(13)).lineLimit(1).minimumScaleFactor(0.7)
                    }.padding(.vertical, 7).frame(maxWidth: .infinity).tile(on, radius: 14)
                }.accessibilityLabel(style.name).accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

/// A colour to choose. Without one, it stands for the way something was painted.
struct Swatch: View {
    var color: UInt32?
    var on: Bool
    var body: some View {
        Group {
            if let color { Circle().fill(Color(hex: color)) }
            else { Circle().fill(Color.milk).overlay(Image(systemName: "paintbrush.pointed.fill").font(.round(14)).foregroundStyle(Color.malt)) }
        }.overlay(Circle().strokeBorder(Color(light: 0xE4CDBD, dark: 0x9A7F73), lineWidth: 1.5)).padding(4)
            .overlay(Circle().strokeBorder(on ? Color.rose : .clear, lineWidth: 2.5)).frame(width: 42, height: 42).frame(minWidth: 44, minHeight: 46)
    }
}
