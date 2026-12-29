import SwiftUI
import Accelerate

/// What a buddy is doing. The arms and hands are drawn apart from the body, so a table can go between them.
enum Pose: String {
    case rest, writeA, writeB, hold, wave, sit, stand, stepA, stepB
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
        case .sit: return "rest"
        default: return rawValue
        }
    }
    var pencil: String? { self == .writeA ? "A" : self == .writeB ? "B" : nil }
    var walking: Bool { [.stand, .stepA, .stepB].contains(self) }
}

/// A buddy, made of pencil and watercolour layers that are coloured in here.
/// The picture is 400 wide and 480 tall. The table edge meets it at 438, and shoes stand at 474.
struct Avatar: View {
    enum Layer: String { case portrait, body, front, whole, hands }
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
        func parts(_ v: UInt32) -> [Double] { [16, 8, 0].map { Double(v >> UInt32($0) & 255) } }
        let own = parts(color), line = parts(kind == .hair ? 0x2A120B : 0x4A1D16), mark = parts(kind == .hair ? 0xFFE0C4 : 0xFFF8EE)
        // Fair hair gets softer lines, so it doesn’t look muddy.
        let light = (0.3 * own[0] + 0.59 * own[1] + 0.11 * own[2]) / 255
        let keep = kind == .hair ? 0.12 + 0.5 * pow(light, 1.6) : 0.18, pale = kind == .hair ? 0.45 : 0.35
        let depth = (1 - keep) * (kind == .hair ? 0.45 + keep : 1)
        return (0..<3).map { (n: Int) -> [UInt8] in
            let middle: Double = own[n]
            let dark: Double = middle * keep + line[n] * depth
            let light: Double = middle * pale + mark[n] * (1 - pale)
            return (0...255).map { (level: Int) -> UInt8 in
                let g = Double(level) / 255
                let shade: Double = g < 0.5 ? dark + (middle - dark) * g * 2 : middle + (light - middle) * (g - 0.5) * 2
                return UInt8(min(255, max(0, shade.rounded())))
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
        if avatar.layer == .hands {
            stack = [Layer(name: "hands-" + avatar.pose.hands, tint: Tint(color: avatar.look.skin))]
        }
        if ![.front, .hands].contains(avatar.layer) { stack += body(avatar.look, avatar.expression, gaze, legs: avatar.layer == .whole ? avatar.pose : nil) }
        if ![.body, .hands].contains(avatar.layer) { stack += front(avatar.look, avatar.pose) }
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
            let step = legs.walking ? legs.rawValue : "sit"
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
    func thing(_ name: String, color: UInt32? = nil, width: CGFloat, folder: String = "Things") -> UIImage {
        let pixels = Int(width * UIScreen.main.scale)
        let size = pixels <= 160 ? 160 : pixels <= 420 ? 420 : pixels <= 1000 ? 1000 : 4000
        let key = Key(ThingKey(name: folder + "/" + name, color: color, width: size))
        if let ready = pictures.object(forKey: key) { return ready }
        guard let whole = load("\(folder)/\(name)", width: size) else { return UIImage() }
        var picture = UIImage(cgImage: whole)
        if let color, let grey = load("\(folder)/\(name)-tint", width: size) {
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
        guard let url = ["png", "jpg"].lazy.compactMap({ Bundle.main.url(forResource: String(parts[1]), withExtension: $0, subdirectory: "Artwork/" + parts[0]) }).first,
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
    var folder = "Things"
    init(_ name: String, color: UInt32? = nil, width: CGFloat, folder: String = "Things") {
        (self.name, self.color, self.width, self.folder) = (name, color, width, folder)
    }
    var body: some View {
        Image(uiImage: Painter.shared.thing(name, color: color, width: width, folder: folder)).resizable().scaledToFit().frame(width: width).accessibilityHidden(true)
    }
}

/// Someone in a room or in town, moving a little.
struct Buddy: View {
    enum Doing: Equatable { case idle, writing, reading, resting }
    enum Mood: Equatable { case wave, cheer, snack(Item) }
    var look: Look
    var layer: Avatar.Layer
    var doing = Doing.idle
    var mood: Mood?
    /// What they have during a break.
    var treat: Item?
    /// Keeps everyone from blinking together.
    var seed = 0.0
    var still = false
    let width: CGFloat

    private struct Moment { var pose = Pose.rest, expression = Avatar.Expression.usual, gaze = Look.Gaze.together, lift = 0.0, holding: String?, asleep = false }
    private func moment(_ t: Double) -> Moment {
        var now = Moment()
        let u = still ? 1 : t + seed * 1.7
        if !still {
            if u.truncatingRemainder(dividingBy: 4.6) < 0.16 { now.expression = .blink }
            now.gaze = [.together, .left, .ahead, .right, .together, .down][Int(u / 2.2) % 6]
            now.lift = sin(u * 1.7) * 0.006
        }
        var having = doing == .resting ? treat : nil
        if case .snack(let item) = mood { having = item }
        switch mood {
        case .wave: now.pose = .wave; now.expression = .happy
        case .cheer: now.expression = .happy; now.lift = still ? 0 : -abs(sin(u * 7)) * 0.03
        default:
            if let having {
                if having == .nap { now.expression = .rest; now.asleep = true }
                else {
                    now.pose = .hold
                    now.holding = having.id
                    if !still && u.truncatingRemainder(dividingBy: 7) < 3.6 && Int(u * 3) % 2 == 0 { now.expression = .chew }
                }
            } else if doing == .writing {
                now.gaze = .down
                now.pose = u.truncatingRemainder(dividingBy: 9) > 7.6 ? .rest : Int(u * 4) % 2 == 0 ? .writeA : .writeB
            } else if doing == .reading {
                now.gaze = .down
                now.pose = .hold
                now.holding = "storybook"
            }
        }
        return now
    }
    private func size(_ name: String) -> (width: Double, middle: Double) {
        switch name {
        case "onigiri": return (0.28, 372)
        case "matcha": return (0.29, 382)
        case "dango": return (0.24, 374)
        case "berryMilk": return (0.22, 370)
        case "storybook": return (0.5, 392)
        default: return (0.34, 382)
        }
    }
    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: still)) { frame in
            let now = moment(frame.date.timeIntervalSinceReferenceDate)
            ZStack {
                Avatar(look: look, layer: layer, pose: layer == .whole && now.pose == .rest ? .sit : now.pose, expression: now.expression, gaze: now.gaze, width: width)
                if layer != .body {
                    if let name = now.holding {
                        let (part, middle) = size(name)
                        Picture(name, width: width * part).offset(y: width * (middle - 240) / 400)
                        // The hands go round it.
                        Avatar(look: look, layer: .hands, pose: now.pose, width: width)
                    }
                    if now.asleep { Picture("dream", width: width * 0.2).offset(x: width * 0.42, y: -width * 0.42) }
                }
            }.offset(y: layer == .front && mood != .cheer ? 0 : now.lift * width)
        }.frame(width: width, height: width * Avatar.ratio)
    }
}
