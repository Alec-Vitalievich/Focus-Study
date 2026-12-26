import SwiftUI

struct Shop: View {
    @EnvironmentObject private var studio: Studio
    @Environment(\.dismiss) private var dismiss
    @State var tab = 0
    /// Opened from the room decorator, which places things itself.
    var purchasingOnly = false
    @State private var selected: Item?
    @State private var bought: Item?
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
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 13) {
                    ForEach(stock) { article($0, 118) }
                }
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
        .confirmationDialog(bought?.details.name ?? "Use item", isPresented: Binding(get: { bought != nil }, set: { if !$0 { bought = nil } }), titleVisibility: .visible) {
            if let item = bought {
                Button(verb(item)) { use(item) }
                Button("Keep for later") {}
            }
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
        return Button { if owned { bought = item } else { selected = item } } label: {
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
            }.padding(.vertical, 12).padding(.horizontal, 6).frame(maxWidth: .infinity).tile()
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
