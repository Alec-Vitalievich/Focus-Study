"""App icons with one of the buddies, drawn from the same parts at full size."""
import re
from parts import *
from canvas import Canvas, box, poly, around
from things import *
def level(im, c, hair):
    """Colours a grey layer. The app does the same sum."""
    c = rgb(c); g = im[..., :1]; k = .12+.5*float(c@np.array([.3,.59,.11],'float32'))**1.6
    dk = c*k+rgb(0x2A120B)*(1-k)*(.45+k) if hair else c*.18+rgb(0x4A1D16)*.82; lt = c*.45+rgb(0xFFE0C4)*.55 if hair else c*.35+rgb(0xFFF8EE)*.65
    return np.concatenate([np.clip(np.where(g < .5, dk+(c-dk)*g*2, c+(lt-c)*(g-.5)*2), 0, 1), im[..., 3:]], 2)
def layer(name, color=None, hair=False):
    f, args = PARTS[name]; s = Sheet(); f(s, *args); a = s.px[..., 3:]; im = np.concatenate([np.where(a > 1e-4, s.px[..., :3]/np.maximum(a,1e-4), .5), a], 2)
    return im if color is None else level(im, color, hair)
def person(names):
    out = np.zeros((1440,1200,4), 'float32')
    for n in names:
        im = layer(*n) if isinstance(n, tuple) else layer(n); a = im[..., 3:]; out[..., :3] = im[..., :3]*a+out[..., :3]*(1-a); out[..., 3:] = a+out[..., 3:]*(1-a)
    return out
def look(hair=0x2B2427, back='long', bangs='fringe-airy', eyes='sparkly', skin=0xFBD9BD, iris=0x2A1A16, mouth='pout', top=0xE9A9A6, outfit='peach', tie=None, tint=0xF2A3B5, wear=(), arms=True):
    H = lambda n: (n, hair, True); S = lambda n: (n, skin)
    names = [H('hair-'+back), S('neck'), ('top-knit',top), 'outfit-'+outfit, S('head-0'), 'blush','freckles','brows-soft','mouth-'+mouth,'white-'+eyes,(f'iris-{eyes}-together',iris,True),f'lids-{eyes}-together']
    if back not in ('curls','crop'): names.append(H('sides-long'))
    names.append(H(bangs)); names += [('tie-'+tie, tint)] if tie else []; names += ['wear-'+w for w in wear]
    if arms: names += [('arms-rest',top), S('hands-rest')]
    return person(names)
def put(c, im, x, y, w):
    """Lays a picture on the canvas. x and y are its top left corner, w its width."""
    h = w*im.shape[0]/im.shape[1]; W, H = int(w*c.s), int(h*c.s); p = cv2.resize(im, (W,H), interpolation=cv2.INTER_AREA if W < im.shape[1] else cv2.INTER_CUBIC); X, Y = int(x*c.s), int(y*c.s); x0, y0, x1, y1 = max(0,X), max(0,Y), min(c.pw,X+W), min(c.ph,Y+H); q = np.clip(p[y0-Y:y1-Y, x0-X:x1-X], 0, 1); r = c.px[y0:y1, x0:x1]
    r[..., :3] = q[..., :3]+r[..., :3]*(1-q[..., 3:]); r[..., 3:] = q[..., 3:]+r[..., 3:]*(1-q[..., 3:])
def paper(color, seed=3): c = Canvas(512, 512, 2, seed, 0xFFFAF0); c.wash(box(-20,-20,552,552), color, wet=.45, grain=.12, edge=0, wob=0); return c
def halo(c, color, a=.7): c.glow(256, 250, 520, 520, color, a)
def cup(c):
    c.draw([(136,414),(150,578,256,584),(362,578,376,414),(136,414)], 0xFFF6EA, width=4); c.draw(ellipse(256,414,240,56), 0xF0E4D2, width=4); c.wash(ellipse(256,417,210,40), 0xA5BE6A); c.pen([[(206,414),(250,402,300,416)],[(230,426),(270,434,306,424)]], 0xDCE8B4, 4); c.flower(256, 482, 30, 0xF4A9BA, 0xF1C35B)
def background():
    c = paper(0xF7C3CB); halo(c, 0xFFEDE6, .6)
    for x, y, r in ((52,56,30),(462,50,34),(26,170,20),(490,164,22),(136,22,17),(376,18,19)): c.flower(x, y, r, 0xFFF9F4, 0xF1C35B)
    return c
def main():
    c = background(); put(c, look(bangs='fringe-full', mouth='smile', tie='bow', tint=0xE27483, top=0x93C2A3, outfit='mint', arms=False), -24, -10, 560); cup(c); return c
def save(c, path, size=1024): p = np.clip(c.px[..., :3], 0, 1); im = Image.fromarray((p*255+.5).astype('uint8')); (im if size == 1024 else im.resize((size,size), Image.LANCZOS)).save(path)

# ---------- one for each kind of buddy, from the finished parts
HAIRS = [0x2B2427, 0x5A3324, 0xC4552F, 0xE3B566, 0xC3CAD4, 0xEE9CB0, 0xB79AD6, 0x7FA9DB]      # The same as Look.iconHairs in the app.
SKINS = [0xFBD9BD, 0xCF9161, 0x7A4630]
CUTS = [f'{a}-{b}' for a in ('bob','long','tied') for b in ('airy','parted','drift','swept','full')]+['crop','shaved','curls','puffs','buns']
SETS = OUT.parents[1]/'BuddyIcons'
def part_(name): return np.asarray(Image.open(OUT/f'{name}.png').convert('RGBA').resize((420,504), Image.BOX), 'float32')/255
def over_(out, im): a = im[..., 3:]; out[..., :3] = im[..., :3]*a+out[..., :3]*(1-a); out[..., 3:] = a+out[..., 3:]*(1-a)
def clear(draw):
    """A layer of its own with nothing behind it."""
    c = Canvas(512, 512, 2, 3); draw(c); p = c.px; return cv2.resize(np.clip(p,0,1), (384,384), interpolation=cv2.INTER_AREA)
def cut_icons(cut):
    style, _, bangs = cut.partition('-'); hair = {'tied':'pigtails'}.get(style, style); bangs = bangs or {'crop':'crop','curls':'curly','puffs':'back','buns':'airy'}.get(style, '')
    back = cv2.resize(np.clip(background().px[..., :3],0,1), (384,384), interpolation=cv2.INTER_AREA); front = clear(cup); n = 0
    for h, color in enumerate(HAIRS):
        H = lambda k: level(part_(k), color, True)
        for t, skin in enumerate(SKINS):
            S = lambda k: level(part_(k), skin, False); b = np.zeros((504,420,4), 'float32')
            if style != 'shaved': over_(b, H('hair-'+hair))
            for im in (S('neck'), level(part_('top-knit'), 0x93C2A3, False), part_('outfit-mint'), S('head-0'), part_('blush'), part_('freckles'), part_('brows-soft'), part_('mouth-smile'), part_('white-sparkly'), level(part_('iris-sparkly-together'), 0x2A1A16, True), part_('lids-sparkly-together')): over_(b, im)
            if style == 'shaved': over_(b, H('shaved'))
            else:
                if style not in ('curls','crop'): over_(b, H('sides-long' if style in ('bob','long') else 'sides-thin'))
                over_(b, H('fringe-'+bangs))
            if style not in ('shaved','crop'): over_(b, level(part_('tie-bow'), 0xE27483, False))
            y = -7; o = back.copy(); q = b[-y:-y+384, 18:18+384]; o = q[..., :3]*q[..., 3:]+o*(1-q[..., 3:]); o = front[..., :3]+o*(1-front[..., 3:])
            im = Image.fromarray((np.clip(o,0,1)*255+.5).astype('uint8')); im = im.convert('RGB')
            for k in (2, 3): im.resize((60*k,60*k), Image.LANCZOS).quantize(160, Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(SETS/f'Buddy-{cut}-{h}-{t}@{k}x.png')
            n += 1
    return n
if __name__ == '__main__':
    if sys.argv[1:] != ['set']: save(main(), OUT.parents[1]/'Assets.xcassets/AppIcon.appiconset/Petal.png')
    SETS.mkdir(exist_ok=True)
    with Pool(4) as pool: print(sum(pool.map(cut_icons, CUTS, 1)), 'buddy icons')
    # iOS needs every icon listed. Loose files stay small, while an asset catalog would store them again at three times the size.
    names = sorted({f.name.split('@')[0] for f in SETS.glob('*.png')}); plist = OUT.parents[1]/'App/Info.plist'; text = plist.read_text()
    listed = '<key>CFBundleIcons</key><dict><key>CFBundleAlternateIcons</key><dict>\n'+''.join(f'<key>{n}</key><dict><key>CFBundleIconFiles</key><array><string>BuddyIcons/{n}</string></array></dict>\n' for n in names)+'</dict></dict>\n'
    text = re.sub(r'<key>CFBundleIcons</key>.*?</dict></dict>\n(?=<|$)', '', text, flags=re.S); plist.write_text(text.replace('</dict>\n</plist>', listed+'</dict>\n</plist>'))
