"""App icons with one of the buddies, drawn from the same parts at full size."""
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
def look(hair=0x2B2427, back='long', bangs='fringe-wispy', eyes='sparkly', skin=0xFBD9BD, iris=0x2A1A16, mouth='pout', top=0xE9A9A6, outfit='peach', tie=None, tint=0xF2A3B5, wear=(), arms=True):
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
ICONS = {}
def icon(f): ICONS[f.__name__] = f; return f
@icon
def a_starry(c=0xF7C3CB):
    c = paper(c); halo(c, 0xFFEDE6, .6)
    for x, y, r in ((44,60,30),(470,54,34),(30,196,18),(488,180,20),(120,24,16),(396,20,18)): c.flower(x, y, r, 0xFFF6F0, 0xF1C35B)
    put(c, look(tie='bow'), -44, 6, 600); return c
@icon
def b_book():
    c = paper(0xB9D3B4); halo(c, 0xF3F6DE, .6); put(c, look(arms=False, top=0xFFF4DE, outfit='sailor'), -34, -6, 580)
    for k in (-1, 1): q = [(256,404),(256+k*110,352,256+k*240,386),(256+k*250,560),(256,570),(256,404)]; c.draw(shift(q,0,-10), 0xFFFBF0, width=3); c.draw(q, 0xE58A9A, width=4, wet=.35); c.pen([[(256+k*30,430),(256+k*120,392,256+k*214,416)]], 0xFFF3EA, 3, .4, .8)
    c.pen([[(256,400),(256,520)]], INK, 4); c.flower(150, 462, 30, 0xFFF6F0, 0xF1C35B); c.flower(362, 462, 30, 0xFFF6F0, 0xF1C35B)
    for k in (-1, 1): im = layer('hands-rest', 0xFBD9BD); im = np.concatenate([im[..., :3]*im[..., 3:], im[..., 3:]], 2); p = im[1200:1360, 455:575] if k < 0 else im[1200:1360, 625:745]; put(c, p, 256+k*200-44, 356, 88)
    return c
@icon
def c_sideswept():
    c = paper(0xF6DD9E); halo(c, 0xFFF8E2, .6)
    for x, y, r in ((40,60,11),(474,70,13),(478,220,9),(30,214,9),(104,22,8),(414,22,9)): c.draw(around(x,y,r*1.9,8,.38), 0xFFFBEE, width=1.8)
    put(c, look(bangs='fringe-swept', eyes='lashes', tie='clips', iris=0x3A2018, top=0xFFF4DE, outfit='sailor'), -44, 6, 600); return c
@icon
def d_matcha():
    c = paper(0xCFE0EC); halo(c, 0xFFFFFF, .5); put(c, look(bangs='fringe-full', mouth='smile', tie='bow', tint=0xE27483, top=0x93C2A3, outfit='mint', arms=False), -24, -10, 560)
    c.draw([(136,414),(150,578,256,584),(362,578,376,414),(136,414)], 0xFFF6EA, width=4); c.draw(ellipse(256,414,240,56), 0xF0E4D2, width=4); c.wash(ellipse(256,417,210,40), 0xA5BE6A); c.pen([[(206,414),(250,402,300,416)],[(230,426),(270,434,306,424)]], 0xDCE8B4, 4); c.flower(256, 482, 30, 0xF4A9BA, 0xF1C35B)
    return c
@icon
def e_night():
    c = paper(0x5B6299); halo(c, 0x9DA3D6, .55); c.draw([(438,18),(392,30,394,72),(402,116,452,108),(424,96,418,66),(416,36,438,18)], 0xF7DE94, width=2.6)
    for x, y, r in ((52,56,12),(104,24,7),(26,150,8),(330,22,7),(484,150,9),(488,40,8),(24,280,8)): c.draw(around(x,y,r*1.7,8,.36), 0xFFF3C8, width=1.2)
    put(c, look(bangs='fringe-rounded', top=0x7F86C0, outfit='night', tie='clips', tint=0xF7DE94), -44, 6, 600); return c
@icon
def f_curls():
    c = paper(0xD9C6E6); halo(c, 0xFBF2FA, .6); r = c.rng
    for x, y in ((40,64),(470,60),(28,220),(486,214),(250,16)): q = [(x,y+16),(x-26,y-2,x-14,y-14),(x-4,y-20,x,y-7),(x+4,y-20,x+14,y-14),(x+26,y-2,x,y+16)]; c.draw(q, 0xF08C9A, width=2)
    put(c, look(back='curls', bangs='fringe-curly', eyes='inky', tie='bow', top=0x93C2A3, outfit='mint', skin=0xF9D9BC), -34, 10, 580); return c
def run(n): c = ICONS[n](); p = np.clip(c.px[..., :3], 0, 1); Image.fromarray((p*255+.5).astype('uint8')).save(f'/tmp/w/icon-{n}.png'); return n
if __name__ == '__main__':
    with Pool(4) as pool: print(pool.map(run, [n for n in ICONS if not sys.argv[1:] or n[0] in sys.argv[1:]]))
