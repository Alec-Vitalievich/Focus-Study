import SwiftUI

/// Everything about your buddy: face, eyes, hair, extras and clothes.
struct Wardrobe: View {
    @EnvironmentObject private var studio: Studio
    @Environment(\.dismiss) private var dismiss
    @State private var look = Look()
    @State private var name = ""
    @State private var tab = 0
    @FocusState private var naming: Bool
    @AppStorage(BuddyIcon.setting) private var matching = true
    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        Page(title: "My buddy", icon: "petal", unsaved: look != studio.data.look || name != studio.data.name, pinned: AnyView(card)) {
            switch tab {
            case 0: face
            case 1: eyes
            case 2: hair
            case 3: extras
            default: clothes
            }
            if BuddyIcon.offered {
                Toggle("Match the app icon to my buddy", isOn: $matching).tint(.seaFill).padding(14).tile()
                    .onChange(of: matching) { _, on in if !on { BuddyIcon.wear(nil) } }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Action(title: "Save character", symbol: "checkmark") {
                studio.data.look = look
                studio.data.name = trimmed
                if BuddyIcon.offered && matching { BuddyIcon.wear(look) }
                dismiss()
            }.disabled(trimmed.isEmpty)
            .padding(.horizontal, 21).padding(.vertical, 10).background(Color.paper)
        }
        .onAppear { (look, name) = (studio.data.look, studio.data.name) }
        // The keyboard would cover the choices.
        .onChange(of: tab) { naming = false }
        .onChange(of: look) { naming = false }
    }
    private var card: some View {
        VStack(spacing: 10) {
            HStack(spacing: 14) {
                Avatar(look: look, width: 138)
                    .background(Circle().fill(Color(light: 0xFFDBD8, dark: 0xBC9088)).frame(width: 132, height: 132))
                VStack(alignment: .leading, spacing: 8) {
                    Text("Name").font(.round(15)).foregroundStyle(Color.malt)
                    HStack(spacing: 5) {
                        TextField("Name", text: $name).onChange(of: name) { _, text in name = String(text.prefix(20)) }.focused($naming).submitLabel(.done)
                        Image(systemName: "pencil").foregroundStyle(Color.malt)
                    }.padding(12).tile(radius: 14)
                    Button { withAnimation(.snappy) { look = .surprise(from: studio.data.owned) } } label: {
                        Label("Surprise me", systemImage: "dice.fill").font(.round(15)).frame(maxWidth: .infinity).frame(height: 44).tile(radius: 14)
                    }
                }
            }.padding(.horizontal, 14).padding(.vertical, 8).frame(maxWidth: 480)
                .background(Color(light: 0xFFEDE3, dark: 0x3B2925), in: RoundedRectangle(cornerRadius: 25))
            PickerBar(labels: ["Face", "Eyes", "Hair", "Extras", "Clothes"], index: $tab)
        }.padding(.horizontal, 21)
    }

    // MARK: Tabs

    @ViewBuilder private var face: some View {
        colors("Skin tone", Look.skins.enumerated().map { ("Skin tone \($0.offset + 1)", $0.element) }, $look.skin)
        choices("Face shape", Array(Look.faces.indices), { Look.faces[$0] }, \.face)
        choices("Mouth", Look.Mouth.allCases, \.name, \.mouth)
        choices("Eyebrows", Look.Brows.allCases, \.name, \.brows)
        VStack(spacing: 12) {
            Toggle("Rosy cheeks", isOn: $look.blush)
            Toggle("Freckles", isOn: $look.freckles)
        }.tint(.seaFill).padding(14).tile()
    }
    @ViewBuilder private var eyes: some View {
        choices("Style", Look.Eyes.allCases, \.name, \.eyes)
        colors("Eye colour", Look.irises, $look.iris)
        choices("Looking", Look.Gaze.allCases, \.name, \.gaze)
        if look.gaze == .around { Hint("Your buddy’s eyes wander around the room.") }
    }
    @ViewBuilder private var hair: some View {
        choices("Style", Look.Hair.allCases, \.name, \.hair)
        if look.hair != .shaved { choices("Bangs", Look.Fringe.allCases, \.name, \.fringe) }
        colors("Hair colour", Look.hairs, $look.color)
        optional("Dipped ends", Look.hairs, $look.tips, start: 0xEE9CB0)
    }
    @ViewBuilder private var extras: some View {
        tiles("In your hair", [nil] + Look.Tie.allCases.map { $0 }, name: { $0?.name ?? "None" }, chosen: look.tie) { $0.tie = $1 }
        if look.tie != nil { colors("Ribbon colour", Look.ribbons, $look.tieColor) }
        VStack(spacing: 12) {
            Toggle("Glasses", isOn: $look.glasses)
            Toggle("Blossom", isOn: $look.blossom)
        }.tint(.seaFill).padding(14).tile()
        let owned = Item.allCases.filter { $0.kind == .extra && studio.data.owned.contains($0) }
        if !owned.isEmpty { tiles("From the shop", [nil] + owned.map { $0 }, name: { $0?.details.name ?? "None" }, chosen: look.extra) { $0.extra = $1 } }
        Hint(owned.isEmpty ? "Find hats, ears and headphones in the shop." : "Hats take the place of a bow or the blossom.")
    }
    @ViewBuilder private var clothes: some View {
        tiles("Outfit", Item.allCases.filter { $0.kind == .outfit && studio.data.owned.contains($0) }, name: \.details.name, chosen: look.outfit) { $0.outfit = $1 }
        optional("Dye it another colour", Look.dyes, $look.dye, start: look.outfit.fabric)
        Hint("Find more outfits, including the sakura kimono, in the shop.")
    }

    // MARK: Pieces

    private func choices<T: Hashable>(_ title: String, _ values: [T], _ name: @escaping (T) -> String, _ path: WritableKeyPath<Look, T>) -> some View {
        tiles(title, values, name: name, chosen: look[keyPath: path]) { $0[keyPath: path] = $1 }
    }
    /// Each choice is shown on your own buddy.
    private func tiles<T: Hashable>(_ title: String, _ values: [T], name: @escaping (T) -> String, chosen: T, set: @escaping (inout Look, T) -> Void) -> some View {
        VStack(alignment: .leading) {
            Text(title)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: values.count == 4 ? 4 : 3), spacing: 8) {
                ForEach(values, id: \.self) { value in
                    let on = value == chosen
                    Button { set(&look, value) } label: {
                        VStack(spacing: 2) {
                            Avatar(look: sample(value, set), width: values.count == 4 ? 72 : 86).portrait()
                            Text(name(value)).font(.round(13)).lineLimit(1).minimumScaleFactor(0.68)
                        }.padding(.vertical, 7).padding(.horizontal, 3).frame(maxWidth: .infinity).tile(on, radius: 16)
                    }.accessibilityLabel(name(value)).accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
    }
    private func sample<T>(_ value: T, _ set: (inout Look, T) -> Void) -> Look {
        var sample = look
        set(&sample, value)
        return sample
    }
    /// Colours to tap, then any colour at all.
    private func colors(_ title: String, _ list: [(name: String, color: UInt32)], _ value: Binding<UInt32>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if !title.isEmpty { Text(title) }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 2)], spacing: 2) {
                ForEach(list, id: \.name) { choice in
                    let on = value.wrappedValue == choice.color
                    Button { value.wrappedValue = choice.color } label: { Swatch(color: choice.color, on: on) }
                        .accessibilityLabel(choice.name).accessibilityAddTraits(on ? .isSelected : [])
                }
                ColorPicker("Any colour", selection: Binding(get: { Color(hex: value.wrappedValue) }, set: { value.wrappedValue = $0.hex }), supportsOpacity: false)
                    .labelsHidden().frame(width: 44, height: 46)
            }
        }
    }
    @ViewBuilder private func optional(_ title: String, _ list: [(name: String, color: UInt32)], _ value: Binding<UInt32?>, start: UInt32) -> some View {
        Toggle(title, isOn: Binding(get: { value.wrappedValue != nil }, set: { value.wrappedValue = $0 ? start : nil })).tint(.seaFill).padding(14).tile()
        if value.wrappedValue != nil { colors("", list, Binding(get: { value.wrappedValue ?? start }, set: { value.wrappedValue = $0 })) }
    }
}

extension Color {
    /// Red, green and blue, without the opacity.
    var hex: UInt32 {
        var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        func byte(_ v: CGFloat) -> UInt32 { UInt32((min(1, max(0, v)) * 255).rounded()) }
        return byte(r) << 16 | byte(g) << 8 | byte(b)
    }
}

/// The icon on the Home Screen. iOS shows a short message each time it changes.
@MainActor enum BuddyIcon {
    static let setting = "matchingIcon"
    static var offered: Bool {
        #if DEBUG
        // The message would cover what the UI tests tap.
        if let value = ProcessInfo.processInfo.environment["PETAL_PREVIEW"], value != "icon" { return false }
        #endif
        return UIApplication.shared.supportsAlternateIcons && UIDevice.current.userInterfaceIdiom == .phone
    }
    /// Nil is the app’s usual icon.
    static func wear(_ look: Look?) {
        let name = look?.icon
        guard UIApplication.shared.alternateIconName != name else { return }
        UIApplication.shared.setAlternateIconName(name) { _ in }
    }
}
