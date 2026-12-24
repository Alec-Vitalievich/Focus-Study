import SwiftUI

private struct DesktopShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: 475))
        p.addQuadCurve(to: CGPoint(x: 6,y: 437), control: CGPoint(x: 0, y: 449))
        p.addLine(to: CGPoint(x: 91,y: 185))
        p.addQuadCurve(to: CGPoint(x: 149,y: 144), control: CGPoint(x: 102,y: 144))
        p.addLine(to: CGPoint(x: 1384,y: 144))
        p.addQuadCurve(to: CGPoint(x: 1444,y: 185), control: CGPoint(x: 1433,y: 144))
        p.addLine(to: CGPoint(x: 1531,y: 436))
        p.addQuadCurve(to: CGPoint(x: 1480,y: 517), control: CGPoint(x: 1551,y: 510))
        for pair in [(1474,655),(1452,674),(1431,983),(1346,985),(1338,665),(1300,664),(1294,812),(1240,812),(1233,632),(303,632),(287,814),(239,814),(233,669),(201,669),(189,985),(100,985),(77,667),(61,654),(54,518)] {
            p.addLine(to: CGPoint(x: pair.0,y: pair.1))
        }
        p.addQuadCurve(to: CGPoint(x: 0, y: 475), control: CGPoint(x: 9,y: 516))
        p.closeSubpath()
        return p.applying(CGAffineTransform(scaleX: rect.width / 1536, y: rect.height / 1024))
    }
}

struct Room: View {
    var data: Profile
    var preview = false
    var edit: (() -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let scale = min(w * 0.96, h * (preview ? 1.02 : 0.92))
            let top = h - scale * (preview ? 0.29 : 0.36)
            let inBedroom = data.place == .bedroom
            let person = scale * 0.565
            let center = top - person * 81 / 240
            let writes = data.current?.started != nil && data.mode == .focus
            let staticScene = reduceMotion || preview || phase != .active
            ZStack {
                Image(uiImage: Art.image(data.place.rawValue)).resizable()
                    .scaledToFill().frame(width: w, height: h).clipped().accessibilityHidden(true)
                if inBedroom {
                    furniture(.floor, size: scale * 0.37, x: w / 2 - scale * 0.345, base: top + scale * 0.145)
                    furniture(.corner, size: scale * 0.36, x: w / 2 + scale * 0.35, base: top + scale * 0.145)
                }
                Group {
                    Color.dusk
                    RadialGradient(colors: [.lamplight, Color(night: 0xFFB066, opacity: 0)], center: UnitPoint(x: 0.5, y: center / max(1, h)),
                                   startRadius: 0, endRadius: max(1, scale * 0.62))
                }.allowsHitTesting(false)
                TimelineView(.animation(minimumInterval: 0.1, paused: staticScene)) { frame in
                    let t = frame.date.timeIntervalSinceReferenceDate
                    let blink = !staticScene && t.truncatingRemainder(dividingBy: 5.2) < 0.16
                    Avatar(look: data.look, layer: .body, blink: blink, resting: data.mode == .rest)
                        .frame(width: person)
                        .offset(y: staticScene ? 0 : sin(t * 1.7) * 1.35)
                }.position(x: w / 2, y: center)
                Image(uiImage: Art.image("Desk")).resizable().frame(width: scale, height: scale * 2/3)
                    .clipShape(DesktopShape()).shadow(color: Color.shade.opacity(0.18), radius: 5, y: 5)
                    .position(x: w / 2, y: top + scale * (1/3 - 144/1536)).accessibilityHidden(true)
                TimelineView(.animation(minimumInterval: 1/24, paused: staticScene || !writes)) { frame in
                    let t = frame.date.timeIntervalSinceReferenceDate
                    let writing = writes && !staticScene ? sin(t * 10) + 0.4 * sin(t * 5) : 0
                    Avatar(look: data.look, layer: .hands, writing: writing, resting: data.mode == .rest)
                        .frame(width: person)
                }.position(x: w / 2, y: center)
                ForEach([Slot.left, .right]) { slot in
                    let item = inBedroom ? data.setup[slot] : travelItem(slot)
                    let size = scale * itemSize(item)
                    if let item {
                        Sticker(item.id, size)
                            .shadow(color: Color.shade.opacity(0.21), radius: 2.5, y: 3)
                            .position(x: w/2 + scale * (slot == .left ? -0.343 : 0.346), y: top + scale * 0.14 - size * 0.47)
                    }
                }
                if !staticScene && data.petals {
                    FallingPetals().allowsHitTesting(false)
                }
                Color.evening.allowsHitTesting(false)
                if let edit {
                    Button(action: edit) {
                        Color.clear.frame(width: person * 0.73, height: person * 0.75).contentShape(Circle())
                    }.accessibilityLabel("Customize character").position(x: w/2, y: center - person * 0.09)
                }
            }.frame(width: w, height: h).clipped()
        }
    }
    func travelItem(_ slot: Slot) -> Item {
        switch data.place {
        case .cafe: return slot == .left ? .flowers : .mug
        case .library: return slot == .left ? .lamp : .books
        case .tea: return slot == .left ? .sakura : .mug
        default: return slot == .left ? .books : .mug
        }
    }
    func itemSize(_ item: Item?) -> CGFloat {
        switch item {
        case .mug: return 0.162
        case .books: return 0.202
        case .lamp, .sakura, .flowers: return 0.26
        case .shelf, .kitten: return 0.245
        default: return 0.219
        }
    }
    @ViewBuilder func furniture(_ slot: Slot, size: CGFloat, x: CGFloat, base: CGFloat) -> some View {
        if let item = data.setup[slot] {
            Sticker(item.id, size).shadow(color: Color.shade.opacity(0.18), radius: 4, y: 3)
                .position(x: x, y: base - size * 0.5)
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
