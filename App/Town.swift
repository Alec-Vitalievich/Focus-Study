import SwiftUI

struct Town: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    var body: some View {
        Page(title: "Study spots", icon: "Town") {
            ForEach(Place.allCases) { place in
                let selected = studio.data.place == place
                Button {
                    studio.data.place = place
                    dismiss()
                } label: {
                    ZStack(alignment: .bottomLeading) {
                        Color.clear.frame(height: 146)
                            .overlay { Image(uiImage: Art.image(place.rawValue)).resizable().scaledToFill() }
                            .overlay(Color.dusk).clipped()
                        LinearGradient(colors: [.clear,.black.opacity(0.65)], startPoint: .center, endPoint: .bottom)
                        HStack {
                            Text(place.title).font(.round(21, .heavy)).foregroundStyle(.white)
                            Spacer()
                            if selected {
                                Label("Here", systemImage: "checkmark").font(.round(13))
                                    .padding(.horizontal, 12).padding(.vertical, 7).background(Color.milk, in: Capsule())
                            }
                        }.padding(15)
                    }.clipShape(RoundedRectangle(cornerRadius: 23))
                        .overlay(RoundedRectangle(cornerRadius: 23).strokeBorder(selected ? Color.coral : Color.clear, lineWidth: 3))
                }.accessibilityIdentifier("place-" + place.id).accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

struct Wardrobe: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    @State private var look = Look()
    @State private var name = ""
    @State private var tab = 0
    @FocusState private var naming: Bool
    var body: some View {
        Page(title: "My character", icon: "petal", unsaved: look != studio.data.look || name != studio.data.name) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(Color(light: 0xFFDBD8, dark: 0xBC9088)).frame(width: 120, height: 120)
                    Sticker("petal", 29).rotationEffect(.degrees(-28)).offset(x: -57, y: -39)
                    Avatar(look: look).frame(width: 129).shadow(color: .shade.opacity(0.17), radius: 2,y: 3)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Name").font(.round(15)).foregroundStyle(Color.malt)
                    HStack(spacing: 5) {
                        TextField("Name", text: $name).onChange(of: name) { _, text in name = String(text.prefix(20)) }
                            .focused($naming).submitLabel(.done)
                        Image(systemName: "pencil").foregroundStyle(Color.malt)
                    }.padding(12).tile(radius: 14)
                }
            }.padding(.leading, 6).padding(.trailing, 16).frame(maxWidth: .infinity)
                .background(Color(light: 0xFFEDE3, dark: 0x3B2925), in: RoundedRectangle(cornerRadius: 25))
            PickerBar(labels: ["Face", "Hair", "Extras", "Clothes"], index: $tab)
            switch tab {
            case 0:
                swatches("Skin tone", Look.skins, $look.skin)
                choices("Face shape", Look.faces, \.face)
                choices("Eyes", Look.eyeStyles, \.eyes)
            case 1:
                swatches("Hair color", Look.colors, $look.color)
                choices("Style", Look.hairstyles, \.hair)
            case 2:
                choices("Accessories", Look.accessories, \.accessory)
                let extras = Item.allCases.filter { $0.kind == .extra && studio.data.owned.contains($0) }
                if !extras.isEmpty {
                    Text("From the shop")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                        extra(nil)
                        ForEach(extras) { extra($0) }
                    }
                }
                Hint(extras.isEmpty ? "Find hats, ears and headphones in the shop." : "These go with glasses. They take the place of the blossom and the bow.")
            default:
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                    ForEach(Item.allCases.filter { $0.kind == .outfit && studio.data.owned.contains($0) }) { item in
                        Button { look.outfit = item } label: {
                            VStack {
                                Avatar(look: sample(item)).frame(width: 76).portrait()
                                Text(item.details.name).font(.round(13)).minimumScaleFactor(0.75).lineLimit(1)
                            }.frame(maxWidth: .infinity).padding(.vertical, 9).tile(item == look.outfit)
                        }.accessibilityAddTraits(item == look.outfit ? .isSelected : [])
                    }
                }
                Hint("Find more outfits, including the sakura kimono, in the shop.")
            }
        }
        .safeAreaInset(edge: .bottom) {
            Action(title: "Save character", symbol: "checkmark") {
                studio.data.look = look
                studio.data.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                dismiss()
            }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .padding(.horizontal, 21).padding(.vertical, 10).background(Color.paper)
        }.onAppear { look = studio.data.look; name = studio.data.name }
            // The keyboard would cover the choices.
            .onChange(of: tab) { naming = false }
            .onChange(of: look) { naming = false }
    }
    func sample(_ item: Item) -> Look {
        var sample = look
        sample.outfit = item
        return sample
    }
    func extra(_ item: Item?) -> some View {
        var sample = look
        sample.extra = item
        return Button { look.extra = item } label: {
            VStack {
                Avatar(look: sample).frame(width: 76).portrait()
                Text(item?.details.name ?? "None").font(.round(13)).minimumScaleFactor(0.7).lineLimit(1)
            }.frame(maxWidth: .infinity).padding(.vertical, 9).tile(item == look.extra)
        }.accessibilityAddTraits(item == look.extra ? .isSelected : [])
    }
    func sample(_ kp: WritableKeyPath<Look, Int>, _ value: Int) -> Look {
        var sample = look
        sample[keyPath: kp] = value
        return sample
    }
    func swatches(_ title: String, _ values: [UInt32], _ index: Binding<Int>) -> some View {
        VStack(alignment: .leading) {
            Text(title)
            HStack(spacing: 5) {
                ForEach(values.indices, id: \.self) { i in
                    Button { index.wrappedValue = i } label: {
                        Circle().fill(Color(hex: values[i])).overlay(Circle().strokeBorder(Color.swatchEdge, lineWidth: 1.5)).padding(4)
                            .overlay(Circle().strokeBorder(i == index.wrappedValue ? Color.rose : .clear,lineWidth: 2))
                            .frame(maxWidth: 48).frame(height: 46)
                    }.accessibilityLabel("\(title) \(i + 1)").accessibilityAddTraits(i == index.wrappedValue ? .isSelected : [])
                }
            }
        }
    }
    func choices(_ title: String, _ values: [String], _ kp: WritableKeyPath<Look,Int>) -> some View {
        VStack(alignment: .leading) {
            Text(title)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(),spacing: 7), count: values.count == 4 ? 4 : 3), spacing: 8) {
                ForEach(values.indices, id: \.self) { i in
                    Button { look[keyPath: kp] = i } label: {
                        VStack(spacing: 1) {
                            Color.clear.frame(height: 60).overlay(alignment: .top) {
                                Avatar(look: sample(kp,i)).frame(width: 78, height: 87.75).offset(y: -2)
                            }.clipped().portrait(inset: 4)
                            Text(values[i]).font(.round(13)).lineLimit(1).minimumScaleFactor(0.68)
                        }.padding(.vertical, 6).frame(maxWidth: .infinity).tile(look[keyPath: kp] == i, radius: 16)
                    }.accessibilityAddTraits(look[keyPath: kp] == i ? .isSelected : [])
                }
            }
        }
    }
}

struct Decorator: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    @State private var slot: Slot = .left
    @State private var draft: [Slot: Item] = [:]
    @State private var shopping = false
    var preview: Profile {
        var p = studio.data
        p.place = .bedroom
        p.setup = draft
        return p
    }
    var body: some View {
        Page(title: "Decorate", icon: "petal", unsaved: draft != studio.data.setup) {
            Room(data: preview, preview: true).frame(height: 273).clipShape(RoundedRectangle(cornerRadius: 24))
            LazyVGrid(columns: [GridItem(.flexible()),GridItem(.flexible())]) {
                ForEach(Slot.allCases) { pick in
                    Button { slot = pick } label: {
                        HStack {
                            if let i = draft[pick] { Sticker(i.id, 30) }
                            else { Image(systemName: "plus.circle.dashed").foregroundStyle(Color.malt) }
                            Text(pick.rawValue).font(.round(15)).lineLimit(1).minimumScaleFactor(0.7)
                        }.frame(maxWidth: .infinity).frame(height: 50).tile(slot == pick, radius: 15)
                    }.accessibilityValue(draft[pick]?.details.name ?? "Empty").accessibilityAddTraits(slot == pick ? .isSelected : [])
                }
            }
            Text("Choose for \(slot.rawValue.lowercased())").font(.round(18,.heavy))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                Button { draft[slot] = nil } label: {
                    Image(systemName: "minus.circle").frame(maxWidth: .infinity).frame(height: 81).tile(draft[slot] == nil)
                }.accessibilityLabel("Clear slot").accessibilityAddTraits(draft[slot] == nil ? .isSelected : [])
                ForEach(Item.allCases.filter { $0.kind == slot.kind && studio.data.owned.contains($0) }) { item in
                    Button {
                        var updated = preview
                        updated.put(item, in: slot)
                        draft = updated.setup
                    } label: {
                        Sticker(item.id, 69).frame(maxWidth: .infinity).frame(height: 81).tile(draft[slot] == item)
                    }.accessibilityLabel(item.details.name).accessibilityAddTraits(draft[slot] == item ? .isSelected : [])
                }
                Button { shopping = true } label: {
                    VStack { Sticker("Shop", 34); Text("Shop").font(.round(14)) }
                        .frame(maxWidth: .infinity).frame(height: 81).tile()
                }
            }
            Action(title: "Save room", symbol: "checkmark") {
                studio.data.setup = draft
                studio.data.place = .bedroom
                dismiss()
            }
        }.onAppear { draft = studio.data.setup }
            .sheet(isPresented: $shopping) {
                Shop(tab: slot.kind == .furniture ? 1 : 0, purchasingOnly: true)
            }
    }
}

struct Shop: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    @State var tab = 0
    var purchasingOnly = false
    @State private var selected: Item?
    @State private var placeItem: Item?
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
                LazyVGrid(columns: [GridItem(.flexible()),GridItem(.flexible())], spacing: 13) {
                    ForEach(stock) { article($0, 118) }
                }
            }
        }
        .alert(item: $selected) { item in
            let price = item.price(in: season)
            guard studio.data.balance >= price else {
                return Alert(title: Text("Keep studying"), message: Text("Earn \(price - studio.data.balance) more \(price - studio.data.balance == 1 ? "coin" : "coins") for \(item.details.name)."), dismissButton: .default(Text("OK")))
            }
            return Alert(title: Text("Buy \(item.details.name)?"), message: Text("Spend \(price) coins and keep this item."), primaryButton: .default(Text("Buy")) {
                if studio.data.buy(item, in: season) {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    if !purchasingOnly { use(item) }
                }
            }, secondaryButton: .cancel())
        }
        .confirmationDialog(placeItem?.details.name ?? "Use item", isPresented: Binding(get: { placeItem != nil }, set: { if !$0 { placeItem = nil } }), titleVisibility: .visible) {
            if let item = placeItem {
                if item.kind == .outfit {
                    Button("Wear now") { studio.data.look.outfit = item; dismiss() }
                } else if item.kind == .extra {
                    Button("Wear now") { studio.data.look.extra = item; dismiss() }
                } else {
                    ForEach(Slot.allCases.filter { $0.kind == item.kind }) { slot in
                        Button("Place in My Room · \(slot.rawValue)") {
                            studio.data.put(item, in: slot)
                            studio.data.place = .bedroom
                            dismiss()
                        }
                    }
                }
                Button("Keep in collection") {}
            }
        }
    }
    var stock: [Item] {
        Item.allCases.filter { $0.kind == Item.Kind.allCases[tab] && $0.season == nil && ($0.gift == nil || studio.data.owned.contains($0)) }.sorted { $0.details.price > 0 && $1.details.price == 0 }
    }
    func wearing(_ item: Item) -> Look {
        var look = studio.data.look
        if item.kind == .extra { look.extra = item } else { look.outfit = item }
        return look
    }
    private func article(_ item: Item, _ size: CGFloat) -> some View {
        let owned = studio.data.owned.contains(item)
        let price = item.price(in: season)
        return Button {
            if owned { use(item) } else { selected = item }
        } label: {
            VStack(spacing: 6) {
                if item.kind == .outfit || item.kind == .extra {
                    Avatar(look: wearing(item)).frame(width: size * 0.93).frame(height: size).portrait()
                } else { Sticker(item.id, size) }
                Text(item.details.name).font(.round(16,.heavy)).lineLimit(1).minimumScaleFactor(0.75)
                Group {
                    if owned {
                        let used = studio.data.setup.values.contains(item) || studio.data.look.outfit == item || studio.data.look.extra == item
                        Label { Text(used ? "In use" : "Owned") } icon: {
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
            LazyVGrid(columns: [GridItem(.flexible()),GridItem(.flexible())], spacing: 13) {
                ForEach(group.items) { article($0, 92) }
            }
            if count == 4 {
                Label("\(group.drift.rawValue) unlocked. Choose them in Settings.", systemImage: "checkmark.circle.fill").font(.round(15)).foregroundStyle(Color.sea)
            } else {
                Hint("Own all four to have \(group.drift.rawValue.lowercased()) float through your room.")
            }
        }.padding(.top, 6)
    }
    func use(_ item: Item) { placeItem = item }
}
