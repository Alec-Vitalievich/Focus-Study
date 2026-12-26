import SwiftUI
import Accelerate

/// What a buddy is doing. The arms and hands are drawn apart from the body, so a table can go between them.
enum Pose: String {
    case rest, writeA, writeB, hold, wave, stand, stepA, stepB
    var arms: String {
        switch self {
        case .hold, .wave: return rawValue
        case .stand, .stepA, .stepB: return "down"
        default: return "rest"
        }
    }
    var hands: String {
        switch self {
        case .stand, .stepA, .stepB: return "down"
        default: return rawValue
        }
    }
    var pencil: String? { self == .writeA ? "A" : self == .writeB ? "B" : nil }
    var walking: Bool { [.stand, .stepA, .stepB].contains(self) }
}

/// A buddy, made of pencil and watercolour layers that are coloured in here.
/// The picture is 400 wide and 480 tall. The table edge meets it at 438, and shoes stand at 474.
struct Avatar: View {
    enum Layer: String { case portrait, body, front, whole }
    enum Expression: String { case usual, blink, rest, chew, happy }
    var look: Look
    var layer = Layer.portrait
    var pose = Pose.rest
    var expression = Expression.usual
    /// Only matters for eyes that look around.
    var gaze: Look.Gaze?
    /// The width it is shown at, so small pictures use less memory.
    var width: CGFloat
    static let ratio: CGFloat = 480 / 400
    /// Portraits leave out the empty space below the sleeves.
    static let portraitRatio: CGFloat = 446 / 400
    var body: some View {
        let portrait = layer == .portrait
        Image(uiImage: Painter.shared.buddy(self)).resizable()
            .frame(width: width, height: width * Avatar.ratio)
            .frame(width: width, height: width * (portrait ? Avatar.portraitRatio : Avatar.ratio), alignment: .top)
            .clipped().accessibilityHidden(true)
    }
}

/// Which colour a grey layer is given. 0 is its darkest line, 0.5 the colour itself and 1 its lightest pencil mark.
struct Tint: Hashable {
    enum Kind { case hair, soft }
    var color: UInt32
    var kind = Kind.soft
    fileprivate var tables: [[UInt8]] {
        let line: UInt32 = kind == .hair ? 0x0E0605 : 0x4A1D16, mark: UInt32 = kind == .hair ? 0xFFE0C4 : 0xFFF8EE
        let deep = kind == .hair ? 0.12 : 0.18, pale = kind == .hair ? 0.45 : 0.35
        return [16, 8, 0].map { shift in
            func part(_ v: UInt32) -> Double { Double(v >> UInt32(shift) & 255) }
            let middle = part(color), dark = middle * deep + part(line) * (1 - deep), light = middle * pale + part(mark) * (1 - pale)
            return (0...255).map { level in
                let g = Double(level) / 255
                return UInt8(min(255, max(0, (g < 0.5 ? dark + (middle - dark) * g * 2 : middle + (light - middle) * (g - 0.5) * 2).rounded())))
            }
        }
    }
}

/// Loads the painted layers, colours them in and keeps the results that are in use.
@MainActor final class Painter {
    static let shared = Painter()
    private final class Key: NSObject {
        let value: AnyHashable
        init(_ value: AnyHashable) { self.value = value }
        override var hash: Int { value.hashValue }
        override func isEqual(_ other: Any?) -> Bool { (other as? Key)?.value == value }
    }
    private struct BuddyKey: Hashable {
        var look: Look, layer: Avatar.Layer, pose: Pose, expression: Avatar.Expression, gaze: Look.Gaze, width: Int
    }
    private struct ThingKey: Hashable { var name: String, color: UInt32?, width: Int }
    private let pictures = NSCache<Key, UIImage>()
    private let layers = NSCache<NSString, CGImage>()
    private init() {
        pictures.totalCostLimit = 90_000_000
        layers.totalCostLimit = 45_000_000
    }

    // MARK: Buddies

    private struct Layer {
        var name: String
        var tint: Tint?
        /// A second colour that fades in towards the ends.
        var tips: UInt32?
    }
    func buddy(_ avatar: Avatar) -> UIImage {
        // 200, 400 or 600 pixels wide.
        let pixels = avatar.width * UIScreen.main.scale
        let width = pixels <= 210 ? 200 : pixels <= 420 ? 400 : 600
        let moving = avatar.look.gaze == .around
        let gaze = moving ? (avatar.gaze ?? .together) : avatar.look.gaze
        let key = Key(BuddyKey(look: avatar.look, layer: avatar.layer, pose: avatar.pose, expression: avatar.expression, gaze: gaze, width: width))
        if let ready = pictures.object(forKey: key) { return ready }
        var stack = [Layer]()
        if avatar.layer != .front { stack += body(avatar.look, avatar.expression, gaze, legs: avatar.layer == .whole ? avatar.pose : nil) }
        if avatar.layer != .body { stack += front(avatar.look, avatar.pose) }
        let picture = paint(stack, width: width, height: width * 6 / 5)
        pictures.setObject(picture, forKey: key, cost: width * width * 24 / 5)
        return picture
    }
    private func body(_ look: Look, _ expression: Avatar.Expression, _ gaze: Look.Gaze, legs: Pose?) -> [Layer] {
        var stack = [Layer]()
        let skin = Tint(color: look.skin), cloth = Tint(color: look.fabric), ribbon = Tint(color: look.tieColor), strands = Tint(color: look.color, kind: .hair)
        func add(_ name: String, _ tint: Tint? = nil) { stack.append(Layer(name: name, tint: tint)) }
        func hair(_ name: String) { stack.append(Layer(name: name, tint: strands, tips: look.tips)) }
        switch look.hair {
        case .shaved: break
        case .braids: hair("hair-crop")
        default: hair("hair-" + look.hair.rawValue)
        }
        if let legs {
            let step = legs.walking ? legs.rawValue : "stand"
            add("legs-" + step, skin)
            add("shoes-" + step)
        }
        add("neck", skin)
        add([.kimono, .indigo, .moonrobe].contains(look.outfit) ? "top-robe" : "top-knit", cloth)
        add("outfit-" + look.outfit.rawValue)
        add("head-\(Look.faces.indices.contains(look.face) ? look.face : 0)", skin)
        if look.blush { add("blush") }
        if look.freckles { add("freckles") }
        add("brows-" + look.brows.rawValue)
        add("mouth-" + (expression == .chew ? "chew" : expression == .happy ? "grin" : look.mouth.rawValue))
        if look.eyes == .happy || expression == .happy { add("lids-happy") }
        else if expression == .blink || expression == .rest { add("lids-closed") }
        else {
            add("white-" + look.eyes.rawValue)
            add("iris-\(look.eyes.rawValue)-\(gaze.rawValue)", Tint(color: look.iris, kind: .hair))
            add("lids-\(look.eyes.rawValue)-\(gaze.rawValue)")
        }
        if look.glasses { add("wear-glasses") }
        if look.hair == .shaved { hair("shaved") }
        else {
            if ![.curls, .crop].contains(look.hair) { hair([.bob, .long, .waves, .halfup].contains(look.hair) ? "sides-long" : "sides-thin") }
            hair("fringe-" + look.fringe.rawValue)
        }
        if look.hair == .braids { hair("over-braids") }
        // A hat takes the place of a headband, and sits where the bow would be.
        let hat = look.extra.map { [.crown, .straw, .beret, .goldStar].contains($0) } ?? false
        if let tie = look.tie, !hat || tie == .ribbons { add("tie-" + tie.rawValue, ribbon) }
        if look.blossom && !hat { add("wear-blossom") }
        if let extra = look.extra { add("wear-" + extra.rawValue) }
        return stack
    }
    private func front(_ look: Look, _ pose: Pose) -> [Layer] {
        var stack = [Layer(name: "arms-" + pose.arms, tint: Tint(color: look.fabric))]
        if let pencil = pose.pencil { stack.append(Layer(name: "pencil-" + pencil)) }
        stack.append(Layer(name: "hands-" + pose.hands, tint: Tint(color: look.skin)))
        return stack
    }

    // MARK: Furniture and rooms

    /// Something painted, with its own colour or another. Pictures that can be recoloured have a second, grey layer.
    func thing(_ name: String, color: UInt32? = nil, width: CGFloat) -> UIImage {
        let pixels = Int(width * UIScreen.main.scale)
        let size = pixels <= 160 ? 160 : pixels <= 420 ? 420 : 4000
        let key = Key(ThingKey(name: name, color: color, width: size))
        if let ready = pictures.object(forKey: key) { return ready }
        guard let whole = load("Things/" + name, width: size) else { return UIImage() }
        var picture = UIImage(cgImage: whole)
        if let color, let grey = load("Things/\(name)-tint", width: size) {
            picture = draw(width: whole.width, height: whole.height) { context, frame in
                context.draw(whole, in: frame)
                if let cloth = self.colour(grey, Tint(color: color)) { context.draw(cloth, in: frame) }
            }
        }
        pictures.setObject(picture, forKey: key, cost: whole.width * whole.height * 4)
        return picture
    }
    /// The height of a painted thing, in its own widths.
    func ratio(_ name: String) -> CGFloat {
        let small = thing(name, width: 40).size
        return small.width > 0 ? small.height / small.width : 1
    }

    // MARK: Paint

    private func paint(_ stack: [Layer], width: Int, height: Int) -> UIImage {
        draw(width: width, height: height) { context, frame in
            for layer in stack {
                guard let plain = self.load("Buddy/" + layer.name, width: width) else { continue }
                guard let tint = layer.tint else { context.draw(plain, in: frame); continue }
                guard var colored = self.colour(plain, tint) else { continue }
                if let tips = layer.tips, let ends = self.colour(plain, Tint(color: tips, kind: tint.kind)) {
                    colored = self.dip(colored, ends) ?? colored
                }
                context.draw(colored, in: frame)
            }
        }
    }
    private func draw(width: Int, height: Int, _ work: (CGContext, CGRect) -> Void) -> UIImage {
        guard let context = canvas(width, height) else { return UIImage() }
        context.interpolationQuality = .high
        work(context, CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage().map { UIImage(cgImage: $0) } ?? UIImage()
    }
    private func canvas(_ width: Int, _ height: Int) -> CGContext? {
        CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }
    private func load(_ name: String, width: Int) -> CGImage? {
        let key = "\(name)|\(width)" as NSString
        if let ready = layers.object(forKey: key) { return ready }
        let parts = name.split(separator: "/")
        guard let url = Bundle.main.url(forResource: String(parts[1]), withExtension: "png", subdirectory: "Artwork/" + parts[0]),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let full = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        // The greys are levels, not light, so they must not be converted on the way in.
        let space = full.colorSpace?.model == .monochrome ? CGColorSpaceCreateDeviceGray() : CGColorSpaceCreateDeviceRGB()
        let image = full.copy(colorSpace: space) ?? full
        let w = min(width, image.width), h = max(1, image.height * w / max(1, image.width))
        guard let context = canvas(w, h) else { return nil }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let result = context.makeImage() else { return nil }
        layers.setObject(result, forKey: key, cost: w * h * 4)
        return result
    }
    /// Swaps each grey for its shade of the colour.
    private func colour(_ image: CGImage, _ tint: Tint) -> CGImage? {
        guard let context = canvas(image.width, image.height), let data = context.data else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        var pixels = vImage_Buffer(data: data, height: vImagePixelCount(image.height), width: vImagePixelCount(image.width), rowBytes: context.bytesPerRow)
        vImageUnpremultiplyData_RGBA8888(&pixels, &pixels, vImage_Flags(kvImageNoFlags))
        let tables = tint.tables
        // The channels are red, green, blue and alpha. Alpha has no table, so it stays as it is.
        vImageTableLookUp_ARGB8888(&pixels, &pixels, tables[0], tables[1], tables[2], nil, vImage_Flags(kvImageNoFlags))
        vImagePremultiplyData_RGBA8888(&pixels, &pixels, vImage_Flags(kvImageNoFlags))
        return context.makeImage()
    }
    /// Hair whose ends are another colour.
    private func dip(_ hair: CGImage, _ ends: CGImage) -> CGImage? {
        let w = hair.width, h = hair.height, frame = CGRect(x: 0, y: 0, width: w, height: h)
        guard let context = canvas(w, h), let fade = CGContext(data: nil, width: 1, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                                             space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue),
              let ramp = CGGradient(colorsSpace: CGColorSpaceCreateDeviceGray(), colors: [CGColor(gray: 0, alpha: 1), CGColor(gray: 1, alpha: 1)] as CFArray, locations: [0, 1])
        else { return nil }
        // Core Graphics counts up from the bottom.
        fade.drawLinearGradient(ramp, start: CGPoint(x: 0, y: CGFloat(h) * (1 - 230.0 / 480)), end: CGPoint(x: 0, y: CGFloat(h) * (1 - 340.0 / 480)),
                                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        guard let mask = fade.makeImage() else { return nil }
        context.draw(hair, in: frame)
        context.setBlendMode(.sourceAtop)
        context.clip(to: frame, mask: mask)
        context.draw(ends, in: frame)
        return context.makeImage()
    }
}

/// Something painted, at a width. `color` paints over the part that can be recoloured.
struct Picture: View {
    let name: String
    var color: UInt32?
    let width: CGFloat
    init(_ name: String, color: UInt32? = nil, width: CGFloat) { self.name = name; self.color = color; self.width = width }
    var body: some View {
        Image(uiImage: Painter.shared.thing(name, color: color, width: width)).resizable().scaledToFit().frame(width: width).accessibilityHidden(true)
    }
}
