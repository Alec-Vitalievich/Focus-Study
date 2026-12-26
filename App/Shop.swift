import SwiftUI

struct Shop: View {
    @EnvironmentObject private var studio: Studio
    @Environment(\.dismiss) private var dismiss
    @State var tab = 0
    /// Opened from the room decorator, which places things itself.
    var purchasingOnly = false
    /// The room as it is in the decorator, for trying things in.
    var room: Profile?
    @State private var selected: Item?
    @State private var bought: Item?
    @State private var trying: Item?
    @State private var sets = false
    private let season = Season.now

    var body: some View {
        Page(title: "Town shop", icon: "Shop") {
            HStack {
                CoinCount(amount: studio.data.balance, size: 19)
                Spacer()
                Text(Edition.community ? "2 coins/min" : "2 coins/min  ·  3 with block").font(.round(14)).foregroundStyle(Color.malt)
            }
            Button { sets.toggle() } label: {
                HStack(spacing: 10) {
                    if sets { Image(systemName: "chevron.left").font(.round(15, .heavy)).frame(height: 46) }
                    else { Sticker(season.items[0].id, 46) }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(sets ? "Back to the shop" : "Seasonal sets").font(.round(17, .heavy))
                        if !sets { Text("\(season.rawValue) is 25% off").font(.round(14)).foregroundStyle(Color.rose) }
                    }
                    Spacer()
                    if !sets { Image(systemName: "chevron.right").font(.round(14, .heavy)).foregroundStyle(Color.malt) }
                }.padding(.horizontal, 14).padding(.vertical, 8).tile()
            }.accessibilityIdentifier("sets")
            if sets {
                ForEach([season] + Season.allCases.filter { $0 != season }) { set($0) }
            } else {
                PickerBar(labels: Item.Kind.allCases.map(\.rawValue), index: $tab)
                if Item.Kind.allCases[tab] == .treat { Hint("Your buddy has the treat you choose during breaks, and can share it with people.") }
                if [.desktop, .furniture].contains(Item.Kind.allCases[tab]) { Hint("Tap Preview to see something in your own room before you buy it.") }
                if Item.Kind.allCases[tab] == .furniture {
                    ForEach(Item.Group.allCases) { group in
                        Text(group.rawValue).font(.round(19, .heavy)).padding(.top, 4)
                        shelf(stock.filter { $0.group == group })
                    }
                } else { shelf(stock) }
            }
        }
        .alert(item: $selected) { item in
            let price = item.price(in: season)
            guard studio.data.balance >= price else {
                return Alert(title: Text("Keep studying"), message: Text("Earn \(coinText(price - studio.data.balance).replacingOccurrences(of: " coin", with: " more coin")) for \(item.details.name)."), dismissButton: .default(Text("OK")))
            }
            return Alert(title: Text("Buy \(item.details.name)?"), message: Text("Spend \(price) coins and keep this item."), primaryButton: .default(Text("Buy")) {
                if studio.data.buy(item, in: season) {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    if !purchasingOnly { bought = item }
                }
            }, secondaryButton: .cancel())
        }
        .sheet(item: $trying) { item in
            TryOut(item: item, price: item.price(in: season), room: room ?? studio.data, purchasingOnly: purchasingOnly) { dismiss() }
        }
        .confirmationDialog(bought?.details.name ?? "Use item", isPresented: Binding(get: { bought != nil }, set: { if !$0 { bought = nil } }), titleVisibility: .visible) {
            if let item = bought {
                Button(verb(item)) { use(item) }
                Button("Keep for later") {}
            }
        }
    }
    private func shelf(_ items: [Item]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 13) {
            ForEach(items) { article($0, 118) }
        }
    }
    private var stock: [Item] {
        Item.allCases.filter { $0.kind == Item.Kind.allCases[tab] && $0.season == nil && ($0.gift == nil || studio.data.owned.contains($0)) }.sorted { $0.details.price > 0 && $1.details.price == 0 }
    }
    private func verb(_ item: Item) -> String {
        switch item.kind {
        case .outfit, .extra: return "Wear now"
        case .treat: return item == .nap ? "Nap on my breaks" : "Have it on my breaks"
        default: return "Put in My Room"
        }
    }
    private func use(_ item: Item) {
        switch item.kind {
        case .outfit: (studio.data.look.outfit, studio.data.look.dye) = (item, nil)
        case .extra: studio.data.look.extra = item
        case .treat: studio.data.treat = item
        default:
            studio.data.bringHome(item)
            studio.data.place = .bedroom
        }
        dismiss()
    }
    private func used(_ item: Item) -> Bool {
        studio.data.placed(item) != nil || studio.data.look.outfit == item || studio.data.look.extra == item || studio.data.treat == item
    }
    private func wearing(_ item: Item) -> Look {
        var look = studio.data.look
        if item.kind == .extra { look.extra = item } else { (look.outfit, look.dye) = (item, nil) }
        return look
    }
    private func article(_ item: Item, _ size: CGFloat) -> some View {
        let owned = studio.data.owned.contains(item), price = item.price(in: season)
        let previews = !owned && [.desktop, .furniture].contains(item.kind)
        return Button { if owned { bought = item } else if previews { trying = item } else { selected = item } } label: {
            VStack(spacing: 6) {
                if item.kind == .outfit || item.kind == .extra {
                    Avatar(look: wearing(item), width: size * 0.89).frame(height: size).portrait()
                } else { Sticker(item.id, size * 0.94).frame(height: size) }
                Text(item.details.name).font(.round(16, .heavy)).lineLimit(1).minimumScaleFactor(0.75)
                Group {
                    if owned {
                        Label { Text(used(item) ? "In use" : "Owned") } icon: {
                            Image(systemName: "checkmark.circle.fill").accessibilityHidden(true)
                        }.font(.round(14)).foregroundStyle(Color.sea)
                    } else {
                        HStack(spacing: 6) {
                            CoinCount(amount: price, size: 15)
                            if price < item.details.price {
                                Text("\(item.details.price)").font(.round(13)).strikethrough().foregroundStyle(Color.malt).accessibilityHidden(true)
                            }
                        }
                    }
                }.frame(height: 25)
                if previews {
                    Label("Preview", systemImage: "eye.fill").font(.round(13, .heavy)).foregroundStyle(Color.rose)
                        .padding(.horizontal, 12).frame(height: 28).background(Color.blush, in: Capsule())
                }
            }.padding(.vertical, 12).padding(.horizontal, 6).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).tile()
                .overlay(alignment: .topTrailing) {
                    if item.canRecolour {
                        Image(systemName: "paintpalette.fill").font(.round(13)).foregroundStyle(Color.malt).padding(11).accessibilityLabel("Comes in many colours")
                    }
                }
        }.disabled(owned && purchasingOnly).accessibilityIdentifier("item-" + item.id)
    }
    private func set(_ group: Season) -> some View {
        let count = group.items.filter(studio.data.owned.contains).count
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(group.rawValue).font(.round(20, .heavy))
                if group == season { Text("25% off").font(.round(13, .heavy)).foregroundStyle(Color.rose) }
                Spacer()
                Text("\(count) of 4").font(.round(15)).foregroundStyle(Color.malt)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 13) {
                ForEach(group.items) { article($0, 92) }
            }
            if count == 4 {
                Label("\(group.drift.rawValue) unlocked. Choose them in Settings.", systemImage: "checkmark.circle.fill").font(.round(15)).foregroundStyle(Color.sea)
            } else {
                Hint("Own all four to have \(group.drift.rawValue.lowercased()) float through your room.")
            }
        }.padding(.top, 6)
    }
}

/// Something from the shop, standing in your own room before you buy it.
struct TryOut: View {
    @EnvironmentObject private var studio: Studio
    @Environment(\.dismiss) private var dismiss
    let item: Item
    let price: Int
    let purchasingOnly: Bool
    /// Closes the shop, and this with it, once it’s in the room.
    var done: () -> Void
    @State private var draft: Profile
    @State private var near = true
    @State private var bought = false

    init(item: Item, price: Int, room: Profile, purchasingOnly: Bool, done: @escaping () -> Void) {
        (self.item, self.price, self.purchasingOnly, self.done) = (item, price, purchasingOnly, done)
        var draft = room
        (draft.place, draft.current) = (.bedroom, nil)
        draft.owned.insert(item)
        draft.bringHome(item)
        _draft = State(initialValue: draft)
    }
    private var missing: Int { price - studio.data.balance }
    var body: some View {
        Page(title: item.details.name, icon: item.id, pinned: AnyView(view)) {
            if bought {
                Label("It’s yours!", systemImage: "checkmark.circle.fill").font(.round(18, .heavy)).foregroundStyle(Color.sea)
            } else {
                HStack {
                    CoinCount(amount: price, size: 19)
                    Spacer()
                    Text("You have \(coinText(studio.data.balance))").font(.round(14)).foregroundStyle(Color.malt)
                }
            }
            if !item.styles.isEmpty {
                Styles(item: item, color: Item.tint(draft.paint[item.id]), chosen: draft.placed(item)?.style) { style in
                    if let n = draft.decor.firstIndex(where: { $0.item == item }) { draft.decor[n].style = style }
                }
            }
            if item.canRecolour { Tints(title: "Try a colour", chosen: draft.paint[item.id] ?? 0) { draft.paint[item.id] = $0 == 0 ? nil : $0 } }
            Hint(item.canRecolour ? "You can move it anywhere, and change its colour whenever you like." : "You can move it anywhere you like.")
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 4) {
                if bought {
                    Action(title: "Put in My Room", symbol: "house.fill") { settle() }
                    Button("Keep for later") { dismiss() }.font(.round(16)).foregroundStyle(Color.malt).frame(height: 44)
                } else {
                    Action(title: missing > 0 ? "\(coinText(missing)) to go" : "Buy for \(coinText(price))", symbol: missing > 0 ? "lock.fill" : "bag.fill") { buy() }
                        .disabled(missing > 0).accessibilityIdentifier("buy")
                }
            }.padding(.horizontal, 21).padding(.vertical, 10).background(Color.paper)
        }
    }
    private var view: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let size = room(w, h)
            // Up close the room is larger than its frame, and what’s cut off would still catch taps meant for the page.
            RoomScene(data: draft, width: size.width, still: true)
                .allowsHitTesting(false).accessibilityHidden(true)
                .offset(x: size.minX, y: size.minY)
                .frame(width: w, height: h, alignment: .topLeading).clipped()
                .overlay(alignment: .bottomTrailing) {
                    Button { withAnimation(.smooth) { near.toggle() } } label: {
                        Label(near ? "Whole room" : "Closer", systemImage: near ? "minus.magnifyingglass" : "plus.magnifyingglass").font(.round(13, .heavy))
                            .padding(.horizontal, 12).frame(height: 34).floating().frame(minHeight: 44)
                    }.padding(8)
                }
        }.aspectRatio(1.5, contentMode: .fit).accessibilityElement(children: .contain).accessibilityLabel("\(item.details.name) in My Room")
    }
    /// Where the room goes in the frame. Up close, the new thing is in the middle.
    private func room(_ w: CGFloat, _ h: CGFloat) -> CGRect {
        guard near, let thing = draft.placed(item) else { return CGRect(x: 0, y: 0, width: w, height: h) }
        let (spot, scale) = draft.standing(thing), wide = item.width * scale, tall = wide * Painter.shared.ratio(thing.picture) * 1.5
        let zoom = min(3, max(1, 0.55 / max(wide, tall)))
        let x = w / 2 - spot.x * w * zoom, y = h / 2 - (spot.y - tall / 2) * h * zoom
        return CGRect(x: min(0, max(w - w * zoom, x)), y: min(0, max(h - h * zoom, y)), width: w * zoom, height: h * zoom)
    }
    private func buy() {
        guard studio.data.buy(item, in: Season.now) else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        if purchasingOnly { dismiss() } else { withAnimation(.snappy) { bought = true } }
    }
    private func settle() {
        var next = studio.data
        next.bringHome(item)
        if let tried = draft.placed(item), let n = next.decor.firstIndex(where: { $0.item == item }) { next.decor[n].style = tried.style }
        next.paint[item.id] = draft.paint[item.id]
        next.place = .bedroom
        studio.data = next
        done()
    }
}
