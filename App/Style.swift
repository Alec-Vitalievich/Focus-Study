import SwiftUI

extension Color {
    init(hex value: UInt32) {
        self.init(red: Double(value >> 16 & 255) / 255, green: Double(value >> 8 & 255) / 255, blue: Double(value & 255) / 255)
    }
    /// Only shows in dark mode.
    init(night value: UInt32, opacity: Double = 1) {
        let night = UIColor(Color(hex: value).opacity(opacity))
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? night : .clear })
    }
    // Text and icons. Rose and sea get lighter at night, so white sits on roseFill and seaFill instead.
    static var cocoa: Color { Color(light: 0x54372F, dark: 0xF6E6D9) }
    static var malt: Color { Color(light: 0x89685B, dark: 0xCDB2A3) }
    static var rose: Color { Color(light: 0xCF5569, dark: 0xFF9DAA) }
    static var sea: Color { Color(light: 0x418573, dark: 0x8CCFB7) }
    static var coral: Color { Color(light: 0xF88191, dark: 0xE27786) }
    static var roseFill: Color { Color(light: 0xCF5569, dark: 0xB24A5D) }
    static var seaFill: Color { Color(light: 0x418573, dark: 0x4A9580) }
    // Surfaces, from the back to the front.
    static var paper: Color { Color(light: 0xFFFAF0, dark: 0x211613) }
    static var milk: Color { Color(light: 0xFFFDF8, dark: 0x30221D) }
    static var raised: Color { Color(light: 0xFFFDF8, dark: 0x5A4137) }
    static var blush: Color { Color(light: 0xFFE1E1, dark: 0x4C2C2E) }
    static var edge: Color { Color(light: 0xF0DCCD, dark: 0x5C463C) }
    static var rim: Color { Color(light: 0xFFFFFF, dark: 0x6A5248) }
    static var shade: Color { Color(light: 0x54372F, dark: 0x000000) }
    // The character has a dark outline and often dark hair, so it keeps a softly lit backdrop at night.
    static let portrait = Color(night: 0xBC9088)
    static let swatchEdge = Color(night: 0x9A7F73)
    // Evening light for the painted scenes.
    static let dusk = Color(night: 0x1D1024, opacity: 0.54)
    static let evening = Color(night: 0x1D1024, opacity: 0.32)
    static let lamplight = Color(night: 0xFFB066, opacity: 0.24)
}

enum Appearance: String, CaseIterable {
    case automatic = "Automatic", light = "Light", dark = "Dark"
    static let setting = "appearance"
    var style: UIUserInterfaceStyle {
        switch self {
        case .automatic: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Applies light or dark and the text size to the whole window, so sheets, full-screen covers, alerts
/// and the keyboard follow them too. A sheet that is already open can miss a change back to
/// Automatic with preferredColorScheme.
struct WindowAppearance: UIViewRepresentable {
    let appearance: Appearance
    let size: AppLook.Size
    final class Probe: UIView {
        var style = UIUserInterfaceStyle.unspecified
        var steps = 0
        override init(frame: CGRect) {
            super.init(frame: frame)
            NotificationCenter.default.addObserver(self, selector: #selector(sizeChanged), name: UIContentSizeCategory.didChangeNotification, object: nil)
        }
        required init?(coder: NSCoder) { fatalError("Not used in a storyboard") }
        @objc private func sizeChanged() { apply() }
        func apply() {
            guard let window else { return }
            if window.overrideUserInterfaceStyle != style { window.overrideUserInterfaceStyle = style }
            guard steps != 0 else {
                if window.traitOverrides.contains(UITraitPreferredContentSizeCategory.self) {
                    window.traitOverrides.remove(UITraitPreferredContentSizeCategory.self)
                }
                return
            }
            // The app’s own value is the phone’s setting, without this change.
            let phone = UIApplication.shared.preferredContentSizeCategory
            let sizes: [UIContentSizeCategory] = [.extraSmall, .small, .medium, .large, .extraLarge, .extraExtraLarge, .extraExtraExtraLarge,
                .accessibilityMedium, .accessibilityLarge, .accessibilityExtraLarge, .accessibilityExtraExtraLarge, .accessibilityExtraExtraExtraLarge]
            let index = (sizes.firstIndex(of: phone) ?? 3) + steps
            window.traitOverrides.preferredContentSizeCategory = sizes[min(sizes.count - 1, max(0, index))]
        }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }
    }
    func makeUIView(context: Context) -> Probe {
        let view = Probe()
        view.isUserInteractionEnabled = false
        view.style = appearance.style
        view.steps = size.steps
        return view
    }
    func updateUIView(_ view: Probe, context: Context) {
        view.style = appearance.style
        view.steps = size.steps
        // Wait until SwiftUI has finished this update before changing the window.
        DispatchQueue.main.async { view.apply() }
    }
}

/// Gives the whole app the chosen lettering, text size, accent colour and light or dark.
struct Dressed<Content: View>: View {
    let appearance: Appearance
    @ViewBuilder var content: () -> Content
    var body: some View {
        content()
            .fontDesign(LookStore.shared.look.text.design)
            .tint(Color.rose)
            .background(WindowAppearance(appearance: appearance, size: LookStore.shared.look.size))
    }
}

extension Font {
    static func round(_ size: CGFloat, _ weight: Weight = .bold) -> Font {
        .system(size: size * LookStore.shared.look.size.factor, weight: weight, design: .chosen(or: .rounded))
    }
}

enum Art {
    private static let sheet: [String: (String, CGRect)] = {
        var map = [String: (String, CGRect)]()
        func add(_ file: String, _ name: String, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
            map[name] = (file, CGRect(x: x, y: y, width: w, height: h))
        }
        add("Stickers", "Focus", 48, 60, 367, 365)
        add("Stickers", "Town", 430, 55, 387, 365)
        add("Stickers", "Shop", 831, 64, 382, 354)
        add("Stickers", "Friends", 20, 457, 428, 330)
        add("Stickers", "Journal", 460, 448, 338, 373)
        add("Stickers", "coin", 840, 447, 368, 375)
        add("Stickers", "book", 28, 872, 405, 332)
        add("Stickers", "cup", 438, 824, 377, 391)
        add("Stickers", "petal", 817, 839, 405, 377)
        add("Decor", "books", 39, 55, 371, 340)
        add("Decor", "mug", 466, 60, 353, 311)
        add("Decor", "lamp", 865, 8, 338, 397)
        add("Decor", "bunny", 45, 435, 341, 375)
        add("Decor", "sakura", 417, 423, 414, 390)
        add("Decor", "fish", 858, 455, 374, 350)
        add("Decor", "shelf", 25, 829, 366, 395)
        add("Decor", "kitten", 424, 902, 400, 298)
        add("Decor", "flowers", 844, 836, 400, 408)
        add("Furniture", "nightstand", 143, 13, 372, 598)
        add("Furniture", "seat", 650, 65, 535, 530)
        add("Furniture", "cabinet", 69, 650, 505, 585)
        add("Furniture", "bookcase", 679, 612, 496, 632)
        add("Seasons", "tulips", 87, 42, 306, 413)
        add("Seasons", "blossomTree", 519, 8, 409, 455)
        add("Seasons", "melon", 991, 137, 414, 310)
        add("Seasons", "surfboard", 1551, 7, 268, 457)
        add("Seasons", "pumpkins", 24, 624, 431, 306)
        add("Seasons", "toadstool", 527, 531, 386, 406)
        add("Seasons", "snowglobe", 1032, 506, 336, 429)
        add("Seasons", "twinkle", 1517, 486, 326, 460)
        add("Seasons", "globe", 55, 1012, 356, 399)
        add("Seasons", "moon", 510, 960, 420, 455)
        add("Seasons", "trophy", 1034, 1006, 332, 407)
        return map
    }()
    private static let cache = NSCache<NSString, UIImage>()
    static func image(_ name: String) -> UIImage {
        if let cached = cache.object(forKey: name as NSString) { return cached }
        let (file, rect) = sheet[name] ?? (name, CGRect.zero)
        guard let url = Bundle.main.url(forResource: file, withExtension: "png", subdirectory: "Artwork"),
              let data = UIImage(contentsOfFile: url.path) else { return UIImage() }
        let result: UIImage
        if !rect.isEmpty, let tile = data.cgImage?.cropping(to: rect) {
            result = UIImage(cgImage: tile)
        } else { result = data }
        cache.setObject(result, forKey: name as NSString)
        return result
    }
}

struct Sticker: View {
    var name: String
    var size: CGFloat
    init(_ name: String, _ size: CGFloat = 26) { self.name = name; self.size = size }
    var body: some View {
        Image(uiImage: Art.image(name)).resizable().scaledToFit()
            .frame(width: size, height: size).accessibilityHidden(true)
    }
}

struct CoinCount: View {
    let amount: Int
    var size: CGFloat = 16
    var body: some View {
        HStack(spacing: 5) {
            Sticker("coin", size * 1.34)
            Text("\(amount)").font(.round(size, .heavy)).monospacedDigit().foregroundStyle(Color.cocoa)
        }.fixedSize()
    }
}

struct Bounce: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.945 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct Action: View {
    var title: String
    var symbol: String?
    var mint = false
    var height: CGFloat = 54
    var action: () -> Void
    @Environment(\.isEnabled) private var enabled
    // Deeper at night, so the button isn’t the brightest thing on the screen.
    private var top: Color { mint ? Color(light: 0x80C9AF, dark: 0x3E826E) : Color(light: 0xFF939C, dark: 0xBE5266) }
    private var bottom: Color { mint ? Color(light: 0x5BAB93, dark: 0x34705F) : Color(light: 0xF87687, dark: 0xAC4559) }
    private var base: Color { mint ? Color(light: 0x418573, dark: 0x234E42) : Color(light: 0xDB596F, dark: 0x7A2F3F) }
    private var glow: Color { mint ? Color(light: 0x418573, dark: 0x000000) : Color(light: 0xCF5569, dark: 0x000000) }
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let symbol { Image(systemName: symbol).font(.round(18, .heavy)).accessibilityHidden(true) }
                Text(title).font(.round(20, .heavy)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(.white).shadow(color: .black.opacity(0.09), radius: 1, y: 1)
            .frame(maxWidth: .infinity).frame(height: height)
            .background(LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.23), lineWidth: 1.5))
            .background(Capsule().fill(base).offset(y: 4))
            .shadow(color: glow.opacity(0.14), radius: 4, y: 5)
        }.buttonStyle(Bounce()).opacity(enabled ? 1 : 0.45).padding(.bottom, 4)
    }
}

extension View {
    func tile(_ selected: Bool = false, radius: CGFloat = 20) -> some View {
        self.background(selected ? Color(light: 0xFFF0EC, dark: 0x46292A) : .milk, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(selected ? Color.coral : Color.edge, lineWidth: selected ? 2 : 1.3))
    }
    /// A lit backdrop for the character on dark tiles. It’s clear in light mode.
    func portrait(inset: CGFloat = 0) -> some View {
        self.background(RoundedRectangle(cornerRadius: 14).fill(Color.portrait).padding(.horizontal, inset))
    }
    func floating() -> some View {
        self.background(Color.milk, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.rim, lineWidth: 1.6))
            .shadow(color: Color(light: 0x6E3013, dark: 0x000000).opacity(0.22), radius: 3, y: 3)
    }
}

struct RoundButton: View {
    let label: String
    let symbol: String
    var active = false
    var size: CGFloat = 44
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.round(size * 0.44, .bold))
                .foregroundStyle(active ? Color.rose : Color.cocoa).frame(width: size, height: size).floating()
        }.accessibilityLabel(label)
    }
}

struct Page<Content: View>: View {
    var title: String
    var icon: String
    /// Closing the page would lose changes, so it asks first.
    var unsaved = false
    @ViewBuilder var content: () -> Content
    @Environment(\.dismiss) var dismiss
    @State private var leaving = false
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Sticker(icon, 35)
                Text(title).font(.round(25, .heavy)).minimumScaleFactor(0.75).lineLimit(1)
                Spacer()
                Button { if unsaved { leaving = true } else { dismiss() } } label: {
                    Image(systemName: "xmark").font(.round(16, .heavy)).frame(width: 40, height: 40)
                        .background(Color.edge.opacity(0.65), in: Circle())
                }.accessibilityLabel("Close")
            }.padding(.horizontal, 21).padding(.top, 23).padding(.bottom, 14)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) { content() }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 21).padding(.bottom, 32).padding(.top, 3)
            }.scrollIndicators(.hidden).scrollDismissesKeyboard(.interactively)
        }.foregroundStyle(Color.cocoa).background(Color.paper).tint(.rose)
            .font(.round(16, .semibold)).buttonStyle(Bounce()).presentationCornerRadius(32)
            .presentationDragIndicator(.visible)
            .interactiveDismissDisabled(unsaved)
            .alert("Discard your changes?", isPresented: $leaving) {
                Button("Discard changes", role: .destructive) { dismiss() }
                Button("Keep editing", role: .cancel) {}
            }
    }
}

struct PickerBar: View {
    var labels: [String]
    @Binding var index: Int
    var body: some View {
        HStack(spacing: 2) {
            ForEach(labels.indices, id: \.self) { i in
                Button {
                    withAnimation(.snappy(duration: 0.2)) { index = i }
                } label: {
                    Text(labels[i]).font(.round(15)).lineLimit(1).minimumScaleFactor(0.75)
                        .foregroundStyle(index == i ? Color.rose : Color.malt)
                        .frame(maxWidth: .infinity).frame(height: 38)
                        .background(index == i ? Color.raised : .clear, in: Capsule())
                }.accessibilityAddTraits(index == i ? .isSelected : [])
            }
        }.padding(4).background(Color(light: 0xF6E8DB, dark: 0x35261F), in: Capsule())
    }
}

struct Hint: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.round(15, .medium)).foregroundStyle(Color.malt).lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
    }
}
