import SwiftUI

extension Look {
    static let skins: [UInt32] = [0xFFF0D8,0xFFD7B1,0xEDB180,0xC38459,0x98593B,0x693D32]
    static let colors: [UInt32] = [0x39313C,0x784332,0xB9633B,0xF1B85E,0xE98596,0x8F729F,0x4F7792,0xDCD3BD]
    static let hairstyles = ["Bob", "Crop", "Buns", "Waves", "Curls", "Shaved"]
    static let faces = ["Round", "Heart", "Soft square"]
    static let eyeStyles = ["Sparkly", "Happy", "Lashes", "Dot"]
    static let accessories = ["None", "Blossom", "Glasses", "Bow"]
    var fabric: UInt32 {
        switch outfit {
        case .peach: return 0xFF9C94
        case .mint: return 0x88CEB4
        case .blue: return 0x81B8E6
        case .kimono: return 0xF880A2
        case .indigo: return 0x535487
        case .honey: return 0xF6BD55
        case .berry: return 0xCB5674
        case .strawberry: return 0xF5727F
        case .night: return 0x4C4F86
        case .cloud: return 0xB9DDF2
        case .cardigan: return 0xFFC3D3
        case .stripes: return 0xFFF7EA
        case .maple: return 0xC9713F
        case .snowflake: return 0x5C8FB8
        case .moonrobe: return 0x6B5CA5
        default: return 0xFFF4D9
        }
    }
}

/// The anchor at (120, 216) meets the back edge of the desk. Hands sit on the book.
struct Avatar: View {
    enum Layer { case portrait, body, hands }
    var look: Look
    var layer: Layer = .portrait
    var blink = false
    var writing: Double = 0
    var resting = false
    var body: some View {
        Canvas { context, size in
            context.withCGContext { c in
                let scale = size.width / 240
                c.scaleBy(x: scale, y: scale)
                c.setLineCap(.round)
                c.setLineJoin(.round)
                let brush = CharacterBrush(c, look)
                switch layer {
                case .body: brush.draw(blink, resting)
                case .hands: brush.hands(writing, resting)
                case .portrait:
                    brush.draw(blink, resting)
                    brush.hands(0, true)
                }
            }
        }.aspectRatio(240 / 270, contentMode: .fit)
    }
}

private final class CharacterBrush {
    typealias Paint = UInt32
    let c: CGContext
    let person: Look
    let skin, hair, fabric: Paint
    let ink: Paint = 0x522F28
    let border: Paint = 0x763E31
    let cream: Paint = 0xFFF5E1

    init(_ context: CGContext, _ p: Look) {
        person = p
        c = context
        skin = Look.skins.indices.contains(p.skin) ? Look.skins[p.skin] : Look.skins[1]
        hair = Look.colors.indices.contains(p.color) ? Look.colors[p.color] : Look.colors[0]
        fabric = p.fabric
    }
    func color(_ v: Paint, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(red: CGFloat(v >> 16 & 255)/255, green: CGFloat(v >> 8 & 255)/255, blue: CGFloat(v & 255)/255, alpha: alpha)
    }
    func tone(_ v: Paint, _ diff: Int) -> Paint {
        func channel(_ n: Paint) -> Paint { Paint(min(255, max(0, Int(n & 255) + diff))) }
        return (channel(v >> 16) << 16) | (channel(v >> 8) << 8) | channel(v)
    }
    /// M, L, quadratic and cubic segments are distinguished by their coordinate count.
    func curve(_ points: [[CGFloat]]) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: points[0][0], y: points[0][1]))
        for p in points.dropFirst() {
            switch p.count {
            case 2: path.addLine(to: CGPoint(x: p[0], y: p[1]))
            case 4: path.addQuadCurve(to: CGPoint(x: p[2], y: p[3]), control: CGPoint(x: p[0], y: p[1]))
            default: path.addCurve(to: CGPoint(x: p[4], y: p[5]), control1: CGPoint(x: p[0], y: p[1]), control2: CGPoint(x: p[2], y: p[3]))
            }
        }
        return path
    }
    func fill(_ path: CGPath, _ v: Paint, _ width: CGFloat = 0, _ stroke: Paint = 0x522F28, _ shade: Int = 0) {
        c.addPath(path)
        if shade > 0 {
            let box = path.boundingBoxOfPath
            let ramp = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: [color(tone(v, shade)), color(v), color(tone(v, -shade))] as CFArray, locations: [0, 0.6, 1])!
            c.saveGState()
            c.clip()
            c.drawLinearGradient(ramp, start: CGPoint(x: box.minX, y: box.minY), end: CGPoint(x: box.midX, y: box.maxY), options: [.drawsAfterEndLocation, .drawsBeforeStartLocation])
            c.restoreGState()
        } else {
            c.setFillColor(color(v))
            c.fillPath()
        }
        if width > 0 {
            c.addPath(path)
            c.setStrokeColor(color(stroke))
            c.setLineWidth(width)
            c.strokePath()
        }
    }
    func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ v: Paint, _ width: CGFloat = 0, _ stroke: Paint = 0x522F28, _ shade: Int = 0) {
        fill(CGPath(ellipseIn: CGRect(x: x-w/2, y: y-h/2, width: w, height: h), transform: nil), v, width, stroke, shade)
    }
    func line(_ p: [[CGFloat]], _ v: Paint, _ width: CGFloat, _ opacity: CGFloat = 1) {
        c.addPath(curve(p))
        c.setStrokeColor(color(v, opacity))
        c.setLineWidth(width)
        c.strokePath()
    }
    func both(_ painter: () -> Void) {
        painter()
        c.saveGState()
        c.translateBy(x: 240, y: 0)
        c.scaleBy(x: -1, y: 1)
        painter()
        c.restoreGState()
    }
    func blossom(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat) {
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.scaleBy(x: size, y: size)
        for _ in 0..<5 {
            fill(curve([[0,1],[-12,-7,-7,-20,0,-15],[8,-19,11,-7,0,1]]),0xFF98AC,1.25,0xA44953,26)
            line([[0,-5],[0,-8]],0xFFE8D6,1.5)
            c.rotate(by: 2 * .pi / 5)
        }
        oval(0,0,9,9,0xFFD05F,1.2,0xAE5D31)
        c.restoreGState()
    }
    func draw(_ blink: Bool, _ resting: Bool) {
        let cut = person.hair
        if cut == 0 || cut == 3 {
            let b: CGFloat = cut == 3 ? 228 : 173
            fill(curve([[28,95],[26,145,14,b,40,b],[80,b+13,156,b+8,200,b],[225,b-1,216,140,209,92],[118,40],[28,95]]),hair,3,ink,27)
            both { line([[39,133],[33,151,42,b-9]],tone(hair,-26),2) }
        }
        if cut == 2 {
            both {
                oval(46,51,70,70,hair,3,ink,23)
                line([[22,43],[27,30,37,28]],tone(hair,60),5,0.8)
                oval(55,74,39,22,0xF17983,2)
            }
        }
        outfit()
        let head: CGPath
        switch person.face {
        case 1: head = curve([[120,36],[25,29,20,133,68,164],[93,182,120,190],[147,182,172,164],[220,133,215,29,120,36]])
        case 2: head = CGPath(roundedRect: CGRect(x: 39,y: 40,width: 162,height: 142), cornerWidth: 34, cornerHeight: 34, transform: nil)
        default: head = curve([[120,33],[46,33,37,88,39,128],[40,167,74,184,120,184],[166,184,200,167,201,128],[203,87,194,33,120,33]])
        }
        both {
            oval(41,134,26,33,skin,2.8,border,18)
            line([[34,134],[37,126,43,133]],0xC96A59,2)
        }
        fill(head,skin,3,border,13)
        c.saveGState()
        c.addPath(head)
        c.clip()
        line([[45,149],[71,193,172,194,195,149]],0xAC503A,10,0.16)
        if cut != 5 {
            line([[38,103],[57,110,65,79],[94,107,124,81,135,78],[158,106,179,92],[195,109]],0xAE4532,13,0.14)
        }
        c.restoreGState()
        both {
            let x: CGFloat = person.face == 1 ? 66 : 63
            c.setAlpha(0.50)
            oval(x,147,24,13,0xFF8088)
            c.setAlpha(1)
            line([[x-4,145],[x-6,149]],0xEB6670,1.4,0.72)
            line([[x+1,145],[x-1,149]],0xEB6670,1.4,0.72)
            line([[74,111],[80,106,91,110]],tone(hair,-4),2.6,0.86)
            if blink || person.eyes == 1 || resting {
                line(resting || blink ? [[74,131],[83,139,92,131]] : [[74,134],[83,120,92,134]],ink,4)
            } else {
                let dot = person.eyes == 3
                oval(83,131,dot ? 13 : 18,dot ? 16 : 25,0x492922,1.8,0x3E231E)
                if !dot {
                    oval(84,138,12,7,0x804636)
                    oval(80,125.5,6.7,7,0xFFF9EF)
                    oval(87,135,3.4,3.5,0xFFE8C0)
                } else { oval(81,127,4,4,0xFFFFFF) }
                if person.eyes == 2 {
                    line([[68,120],[72,125,77,123]],ink,3.5)
                    line([[71,115],[74,120,79,120]],ink,3)
                }
            }
        }
        fill(curve([[117,144],[121,139],[124,144],[121,147,117,144]]),0xD67E5C)
        line([[112,155],[119,162,128,155]],ink,2.9)
        if person.accessory == 2 {
            both {
                line([[39,119],[58,126]],0x633C31,3)
                c.setAlpha(0.15)
                oval(84,131,53,46,0xFFFFFF)
                c.setAlpha(1)
                c.setLineWidth(3)
                c.setStrokeColor(color(ink))
                c.strokeEllipse(in: CGRect(x: 58, y: 108, width: 52, height: 46))
                line([[65,126],[70,116,77,116]],0xFFFFFF,2.5,0.82)
            }
            line([[110,130],[120,124,130,130]],ink,3)
        }
        hairdo(cut)
        if let extra = person.extra {
            wear(extra)
            return
        }
        switch person.accessory {
        case 1:
            blossom(185,87,1.14)
            blossom(203,103,0.56)
        case 3:
            c.saveGState()
            c.translateBy(x: 180, y: 61)
            c.rotate(by: 0.49)
            fill(curve([[0,0],[-25,-30,-36,1,-24,15],[-15,20,16,-23,24,-14],[32,-4,32,31,0,0]]),0xFA7487,2,0x963F49,25)
            oval(0,0,14,15,0xFF9FA1,2,0x963F49)
            c.restoreGState()
        default: break
        }
    }
    func star(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ v: Paint, _ width: CGFloat = 1.6) {
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.scaleBy(x: size, y: size)
        fill(curve([[0,-10],[2.6,-3.4],[9.6,-3],[4.2,1.6],[6,8.4],[0,4.6],[-6,8.4],[-4.2,1.6],[-9.6,-3],[-2.6,-3.4],[0,-10]]),v,width,0xA66A2C,18)
        c.restoreGState()
    }
    func leaf(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ turn: CGFloat, _ v: Paint = 0x8FBF62) {
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.rotate(by: turn)
        c.scaleBy(x: size, y: size)
        fill(curve([[0,0],[-9,-10,0,-22],[9,-10,0,0]]),v,1.4,0x55702F,18)
        c.restoreGState()
    }
    /// Things from the shop go on top of the hair.
    func wear(_ item: Item) {
        switch item {
        case .ears:
            both {
                fill(curve([[42,62],[34,8],[42,2,50,8],[92,34],[60,40,42,62]]),0xFFF3E4,2.8,ink,20)
                fill(curve([[50,49],[46,21],[78,37],[60,40,50,49]]),0xFFA9B4)
            }
        case .headphones:
            line([[37,112],[22,14,120,12],[218,14,203,112]],ink,15)
            line([[37,112],[22,14,120,12],[218,14,203,112]],0xFFF3E4,9.5)
            both {
                fill(CGPath(roundedRect: CGRect(x: 19, y: 96, width: 33, height: 56), cornerWidth: 15, cornerHeight: 15, transform: nil),0xF98BA0,2.8,ink,26)
                oval(35,124,14,26,0xFFC4CF,1.6,border)
            }
        case .stars:
            star(183,72,1.55,0xFFD257)
            star(203,97,0.95,0xFFB4C6)
            star(161,52,0.85,0x9FD4EE)
        case .goldStar:
            line([[42,72],[120,18,198,72]],0xA66A2C,9)
            line([[42,72],[120,18,198,72]],0xFBD067,5.5)
            star(120,35,2.7,0xFFD03F,1.1)
            star(80,45,1.1,0xFFE48A)
            star(160,45,1.1,0xFFE48A)
        case .crown:
            line([[39,86],[120,20,201,86]],0x6E9A47,6)
            for (x, y, turn) in [(52.0,72.0,-1.3),(82,50,-0.7),(158,50,0.7),(188,72,1.3),(103,43,-0.3),(138,43,0.4)] as [(CGFloat, CGFloat, CGFloat)] { leaf(x,y,0.95,turn) }
            blossom(120,44,1.16)
            blossom(89,52,0.86)
            blossom(151,52,0.86)
            blossom(62,68,0.74)
            blossom(178,68,0.74)
            blossom(45,86,0.56)
            blossom(195,86,0.56)
        case .straw:
            fill(curve([[8,82],[14,58,64,52],[176,52],[226,58,232,82],[214,96,120,74],[26,96,8,82]]),0xF4D28B,2.8,ink,22)
            fill(curve([[58,62],[60,4,120,4],[180,4,182,62],[120,78,58,62]]),0xF9DDA0,2.8,ink,26)
            fill(curve([[58,62],[58,46],[120,62,182,46],[182,62],[120,79,58,62]]),0xF07D8C,2.2,ink,16)
            line([[78,30],[90,14,108,12]],0xFFF6D8,5,0.8)
            blossom(166,58,0.8)
        case .beret:
            fill(curve([[40,72],[18,48,54,22],[96,-4,152,10],[214,22,206,64],[160,50,120,52],[76,54,40,72]]),0xC24B66,2.8,ink,28)
            line([[122,12],[122,6,130,5]],ink,8)
            line([[122,12],[122,6,130,5]],0xC24B66,4)
            line([[56,44],[72,24,96,18]],0xF08BA0,5,0.75)
            leaf(178,48,0.8,0.5)
            oval(170,50,11,11,0xFFD25C,1.6,border)
        case .earmuffs:
            line([[38,112],[28,14,120,13],[212,14,202,112]],ink,11)
            line([[38,112],[28,14,120,13],[212,14,202,112]],0x8FC4E0,6)
            both {
                for (x, y) in [(24.0,112.0),(44,108),(22,132),(46,134),(34,144),(34,102)] as [(CGFloat, CGFloat)] { oval(x,y,25,25,0xFFFFFF,2.4,0xA98A86) }
                oval(34,122,38,42,0xFFFFFF)
                line([[24,114],[28,107,36,108]],0xF6D6DC,3)
            }
        default: break
        }
    }
    func hairdo(_ style: Int) {
        if style == 5 { return }
        let bright = tone(hair,52)
        if style == 4 {
            oval(120,60,161,75,hair,2.7,ink,22)
            for i in 0...10 {
                let a = CGFloat(i) * .pi / 10
                let x = 120 - 78 * cos(a), y = 99 - 58 * sin(a)
                oval(x,y,45,47,hair,2.2,ink,16)
                line([[x-14,y-8],[x-10,y-15,x-6,y-15]],bright,3,0.8)
            }
            for x: CGFloat in [72,102,135,165] { oval(x,73,42,43,hair,2,ink,13) }
            return
        }
        let fringe: [[CGFloat]]
        if style == 1 {
            fringe = [[205,120],[182,110,176,73],[165,86,119,99],[127,84],[100,101,74,100],[79,88],[64,91,43,120],[25,98,35,74],[21,77],[39,46,71,39],[62,27],[91,30,130,13],[125,23],[186,15,214,69,205,120]]
        } else if style == 3 {
            fringe = [[35,130],[13,42,81,8,125,27],[203,10,228,88,198,143],[191,110,145,98,136,60],[131,96,55,84,35,130]]
        } else {
            fringe = [[34,141],[8,64,58,20,112,22],[169,15,230,53,205,146],[188,131,183,92],[163,101,141,79],[143,96],[112,100,97,82],[98,99],[72,104,66,83],[51,114,47,136],[42,151,34,141]]
        }
        fill(curve(fringe),hair,3,ink,23)
        if style == 0 || style == 2 {
            line([[68,64],[62,75,66,83]],tone(hair,-25),2)
            line([[128,49],[129,66,142,81]],tone(hair,-25),2)
            line([[180,66],[178,78,184,94]],tone(hair,-25),2)
            line([[114,25],[96,11,112,3,126,17]],tone(hair,-15),2.8)
        }
        line([[49,72],[58,53,79,46]],bright,7,0.8)
        line([[84,44],[91,42]],bright,6,0.7)
        line([[48,84],[51,80]],bright,4,0.85)
        line([[165,47],[178,51,186,66]],bright,5,0.54)
        line([[57,61],[62,55,67,53]],0xFFE5BB,2.5,0.78)
        oval(74,60,4,4,0xFFDDB4)
    }
    func outfit() {
        let o = person.outfit
        fill(curve([[54,246],[55,195,74,176,99,170],[139,170],[176,169,185,211,186,246],[54,246]]),fabric,3,border,18)
        if o == .kimono || o == .indigo {
            line([[148,179],[94,239]],cream,13)
            line([[89,178],[146,235]],cream,15)
            line([[89,178],[146,235]],tone(fabric,-40),3)
            blossom(152,202,0.55)
            blossom(83,194,0.35)
            line([[73,226],[165,226]],0xF8BE49,18)
        } else if o == .mint || o == .honey {
            both {
                oval(93,184,52,24,tone(fabric,12),2,border)
                line([[106,192],[104,211]],cream,3)
            }
        } else if o == .strawberry {
            for (x, y) in [(76.0,214.0),(98,234),(146,232),(166,212),(120,222),(82,238),(160,238)] as [(CGFloat, CGFloat)] { line([[x,y],[x,y+3.5]],0xFFE9A8,3) }
            both { for turn: CGFloat in [2.3, 2.75, 3.2] { leaf(102 - (turn - 2.3) * 22,181,1.05,turn) } }
            oval(120,186,40,13,0x8FBF62,2,0x55702F)
        } else if o == .night {
            both {
                oval(93,184,52,24,tone(fabric,18),2,border)
                line([[106,192],[104,211]],0xFFE48A,3)
            }
            star(76,216,0.6,0xFFE48A,0)
            star(150,228,0.85,0xFFE48A,0)
            star(92,236,0.45,0xFFFFFF,0)
            star(170,208,0.45,0xFFFFFF,0)
        } else if o == .cloud {
            for (x, y) in [(84.0,212.0),(150,226),(104,238)] as [(CGFloat, CGFloat)] {
                oval(x-6,y+2,13,9,0xFFFFFF)
                oval(x+6,y+2,13,9,0xFFFFFF)
                oval(x,y-2,13,12,0xFFFFFF)
            }
            both { fill(curve([[84,177],[86,198,110,204,120,184],[84,177]]),0xFFFFFF,2,0x7FA6C4) }
            oval(120,204,7,7,0xFFE48A,1.5,border)
        } else if o == .cardigan || o == .maple {
            fill(curve([[92,174],[120,226],[148,174],[92,174]]),cream,2,border)
            line([[120,226],[120,246]],border,2)
            line([[91,175],[120,227],[149,175]],tone(fabric,-34),5)
            oval(126,234,7,7,cream,1.5,border)
            if o == .cardigan {
                blossom(78,212,0.5)
                blossom(162,212,0.5)
                blossom(94,234,0.36)
            } else {
                for (x, y, turn) in [(78.0,218.0,-0.5),(162,218,0.5),(98,240,0.2)] as [(CGFloat, CGFloat, CGFloat)] { leaf(x,y,0.75,turn,0xF6BD55) }
            }
        } else if o == .stripes {
            c.saveGState()
            c.addPath(curve([[54,246],[55,195,74,176,99,170],[139,170],[176,169,185,211,186,246],[54,246]]))
            c.clip()
            for y: CGFloat in [196, 212, 228, 244] { line([[50,y],[120,y+8,190,y]],0x4F86B5,5.5) }
            c.restoreGState()
            line([[94,176],[120,196,146,176]],0x4F86B5,7)
            fill(curve([[120,200],[104,190],[104,212],[120,200],[136,190],[136,212],[120,200]]),0xF0626F,2,border)
        } else if o == .snowflake {
            line([[62,214],[120,224,178,214]],0xFFFFFF,3)
            line([[60,240],[120,250,180,240]],0xFFFFFF,3)
            for x: CGFloat in [78, 106, 134, 162] {
                let y: CGFloat = 230 + (1 - abs(x - 120) / 60) * 5
                for turn in 0..<3 {
                    let a = CGFloat(turn) * .pi / 3
                    line([[x - cos(a) * 6,y - sin(a) * 6],[x + cos(a) * 6,y + sin(a) * 6]],0xFFFFFF,2)
                }
            }
            fill(curve([[88,174],[120,204,152,174],[146,190,120,196],[94,190,88,174]]),0xFFFFFF,2,0x6F94B4)
        } else if o == .moonrobe {
            line([[148,179],[94,239]],0xFFE9A8,13)
            line([[89,178],[146,235]],0xFFE9A8,15)
            line([[89,178],[146,235]],tone(fabric,-40),3)
            star(152,204,0.8,0xFFE48A,0)
            star(80,200,0.55,0xFFFFFF,0)
            star(167,190,0.4,0xFFFFFF,0)
            line([[73,226],[165,226]],0xF7B7CC,18)
            oval(120,226,22,22,0xFFE48A,2,border)
            oval(125,223,16,16,0xF7B7CC)
        } else if o == .sailor {
            line([[76,184],[120,208],[164,184]],0x344D70,17)
            line([[76,184],[120,208],[164,184]],cream,2)
            oval(120,211,22,13,0xE95062,1.5)
        } else {
            both {
                fill(curve([[84,177],[87,199,111,206,120,181],[84,177]]),cream,2,0xB2664E)
            }
            oval(120,202,7,7,0xFFEFA1,1.5,border)
            oval(120,215,7,7,0xFFEFA1,1.5,border)
        }
    }
    func hands(_ movement: Double, _ resting: Bool) {
        c.saveGState()
        both {
            fill(curve([[65,193],[49,201,39,226,56,235],[67,242,85,231,88,220],[74,197,65,193]]),fabric,2.5,border,18)
            line([[55,229],[60,212,76,212]],tone(fabric,-33),1.8)
            fill(curve([[62,227],[64,207,81,206],[91,221],[88,236,71,239],[62,227]]),tone(fabric,14),2,border,12)
        }
        oval(157,228,33,23,skin,2.4,border,12)
        line([[153,234],[154,237]],tone(skin,-42),1.5)
        c.translateBy(x: movement * 4, y: movement * 1.6)
        oval(81,226,28,26,skin,2.3,border,12)
        if !resting {
            c.saveGState()
            c.translateBy(x: 87, y: 226)
            c.rotate(by: -0.59 + movement * 0.04)
            fill(curve([[-4,-47],[4,-47],[4,17],[0,28],[-4,17],[-4,-47]]),0xFFC94F,1.8,ink)
            line([[-1,-38],[-1,14]],0xFFF0BE,2)
            line([[-3,-45],[3,-45]],0xEE7795,5)
            line([[-3,-38],[3,-38]],0x9EC7C4,4)
            line([[0,24],[0,28]],ink,3)
            c.restoreGState()
            oval(82,229,22,15,skin,1.9,border,9)
        }
        c.restoreGState()
    }
}
