#!/usr/bin/env python3
"""Draws the buddy’s parts into Artwork/Buddy. Needs numpy, opencv, pillow and pycairo.

Parts for hair, skin, eyes and cloth (GREY, below) are grey. The app maps their greys to the chosen
colour: 0 is its darkest line, 0.5 the colour itself and 1 its lightest pencil mark. The other parts keep their colours.
Run it with part names to redraw only those."""
import sys
from pathlib import Path
from multiprocessing import Pool
import numpy as np
from PIL import Image
from brush import *

OUT = Path(__file__).resolve().parents[2]/'Artwork/Buddy'
INK, LINE = 0x33201C, 0x6B3A2C
MID, DARK, EDGE, LIGHT, GLINT = (np.full(3, v, 'float32') for v in (.5, .2, .12, .70, .86))
HEADS = [[(200,72),(282,72,336,120,336,196),(336,262,278,298,200,298),(122,298,64,262,64,196),(64,120,118,72,200,72)],
         [(200,72),(290,68,344,118,338,190),(330,250,256,302,200,302),(144,302,70,250,62,190),(56,118,110,68,200,72)],
         [(200,72),(290,70,334,104,336,176),(342,254,310,296,200,298),(90,296,58,254,64,176),(66,104,110,70,200,72)]]
EYES = ((-1,136,206),(1,264,206))
PARTS = {}

def part(name, *args):
    def keep(f): PARTS[name] = (f, args); return f
    return keep
def many(name, choices):
    def keep(f):
        for c in choices: PARTS[f'{name}-{c}'] = (f, (c,))
        return f
    return keep
def mirror(k, p): return [tuple((200+k*(v-200)) if i % 2 == 0 else v for i, v in enumerate(q)) for q in p]
def lerp(a, b, t): return a*(1-t)+b*t

# ---------- head

@many('head', range(3))
def head(s, face):
    for k in (-1, 1):
        e = ellipse(200+k*136, 216, 38, 48, .12*k)
        s.wash(s.shape(e), MID, edge=.12); s.outline(e, EDGE, 1.7)
        s.strokes([[(200+k*145,206),(200+k*132,206,200+k*134,222)]], EDGE, 1.5, .4, .8)
    p = HEADS[face]
    s.wash(s.shape(p), MID, wet=.045, grain=.07, edge=.08)
    s.clip = s.wobble(s.shape(p), 1.2); s.glow(200, 92, 300, 96, .30, .5); s.clip = None
    s.outline(p, EDGE, 1.9, 2, .4)

@part('blush')
def blush(s):
    for k in (-1, 1):
        s.glow(200+k*138, 218, 24, 32, 0xEE7F88, .4)
        s.glow(200+k*74, 254, 92, 54, 0xEE7F88, .74); s.glow(200+k*80, 258, 48, 28, 0xE9707C, .45)
        s.strokes([[(200+k*(72+i*7),250),(200+k*(69+i*7),262)] for i in range(3)], 0xD9606E, 1.3, .6, .5)
    s.glow(200, 240, 74, 40, 0xEE7F88, .55)
@part('freckles')
def freckles(s):
    r = np.random.default_rng(5); spot = rgb(0xA5563F)
    for k in (-1, 1):
        for _ in range(8): s.lay(spot, s.shape(ellipse(200+k*(74+r.normal(0,17)), 257+r.normal(0,7), 2.6, 2.3))*.62)
    for _ in range(7): s.lay(spot, s.shape(ellipse(200+r.normal(0,15), 236+r.normal(0,3.5), 2.4, 2.2))*.56)
@many('brows', ['soft','worried','straight'])
def brows(s, kind):
    for k, cx, cy in EYES:
        out, mid, inn = {'soft': (-58,-68,-59), 'worried': (-52,-62,-68), 'straight': (-60,-62,-61)}[kind]
        s.strokes([[(cx+k*24,cy+out),(cx+k*4,cy+mid,cx-k*16,cy+inn)]], INK, 2.2, .5, .7)
@many('mouth', ['pout','smile','open','chew','grin','cat'])
def mouth(s, kind):
    s.strokes([[(194,245),(200,236,206,245)]], LINE, 2.0, .35, .9, jitter=.2)
    pen = lambda q: s.strokes([q], LINE, 2.6, .25, .95, jitter=.2)
    if kind == 'pout': pen([(192,267),(200,260,208,267)])
    elif kind == 'smile': pen([(188,261),(200,272,212,261)])
    elif kind == 'cat': pen([(187,262),(193,271,200,263)]); pen([(200,263),(207,271,213,262)])
    elif kind == 'open': o = ellipse(200, 267, 17, 15); s.wash(s.shape(o), 0x8E3B3A, wob=.4); s.outline(o, LINE, 1.5, 1)
    elif kind == 'grin':
        o = [(186,260),(200,264,214,260),(212,280,200,280),(188,280,186,260)]; s.wash(s.shape(o), 0x8E3B3A, wob=.3); s.clip = s.shape(o)
        s.lay(rgb(0xE58A8C), s.shape(ellipse(200,281,16,10))); s.clip = None; s.outline(o, LINE, 1.7, 1)
    else: pen([(191,265),(196,260,200,265),(204,270,209,264)]); s.glow(152, 268, 40, 26, 0xE9707C, .3)

# Pupils sit together, towards the nose. The other directions are for eyes that look around.
GAZE = {'together': None, 'left': (-10,2), 'right': (10,2), 'down': (0,10), 'ahead': (0,1)}
OPEN = ('sparkly','lashes','dot','inky','sleepy')
SIZE = {'dot': (58,54,38,42), 'inky': (76,64,53,58), 'sleepy': (74,60,51,55)}
def eye_at(k, cx, cy, style, gaze):
    w, h, iw, ih = SIZE.get(style, (76,66,53,58)); g = GAZE[gaze]
    gx, gy = g if g else (-k*(w-iw)*.52, 2.5)
    return w, h, iw, ih, cx+gx, cy+gy, .13*k
@many('white', OPEN)
def white(s, style):
    for k, cx, cy in EYES:
        w, h, *_ , turn = eye_at(k, cx, cy, style, 'ahead'); m = s.shape(ellipse(cx, cy, w, h, turn)); s.lay(rgb(0xFFFDF8), m); s.clip = m
        s.glow(cx, cy-h*.52, w*1.1, 26, 0xB9A5A0, .35); s.clip = None
@many('iris', [f'{a}-{b}' for a in OPEN for b in GAZE])
def iris(s, kind):
    style, gaze = kind.split('-')
    for k, cx, cy in EYES:
        w, h, iw, ih, ix, iy, turn = eye_at(k, cx, cy, style, gaze); s.clip = s.shape(ellipse(cx, cy, w, h, turn))
        oval = s.shape(ellipse(ix, iy, iw, ih, turn*2)); s.wash(oval, .42, wet=.25, grain=.4, edge=.45, wob=.6)
        s.clip = s.clip*s.wobble(oval, .6)
        s.strokes([[(ix+np.cos(a)*7,iy+np.sin(a)*8),(ix+np.cos(a)*iw*.46,iy+np.sin(a)*ih*.46)] for a in np.linspace(.2,2.94,19)], .74, 2.6, .55, .75)
        s.glow(ix, iy-ih*.42, iw, ih*.6, .06, .85)
        s.lay(rgb(.02), s.wobble(s.shape(ellipse(ix, iy-2, iw*.54, ih*.56)), 1)*.94)
        if style == 'inky':
            r = s.rng; s.lay(rgb(.04), oval*.8)
            s.strokes([[(ix+r.uniform(-.5,.5)*iw,iy-ih*.5),(ix+r.uniform(-.5,.5)*iw,iy,ix+r.uniform(-.5,.5)*iw,iy+ih*.5)] for _ in range(30)], .3, 1.6, .75, .6)
        s.clip = None
@many('lids', [f'{a}-{b}' for a in OPEN for b in GAZE]+['happy','closed'])
def lids(s, kind):
    for k, cx, cy in EYES:
        if kind in ('happy', 'closed'):
            up = kind == 'happy'
            q = [(cx-31,cy+(12 if up else 2)),(cx,cy+(-30 if up else 30),cx+31,cy+(12 if up else 2))]
            for w in (4.8, 3.2): s.strokes([q], INK, w, .25, .95, taper=(.3,.3))
            for x, dx in ((30,12),(21,9),(9,4)):
                y = cy+(12-21*(1-(x/31)**2) if up else 2+14*(1-(x/31)**2))
                a = (cx+k*x, y); s.strokes([[a,(a[0]+k*dx, y+(-10 if up else 10))]], INK, 2.8, .25, .95, taper=(0,.8))
            continue
        style, gaze = kind.split('-'); w, h, iw, ih, ix, iy, turn = eye_at(k, cx, cy, style, gaze); small = style == 'dot'; pale = rgb(0xFFFDF6)
        if style != 'inky':
            s.lay(pale, s.shape(ellipse(ix-9, iy-12, *((8,9) if small else (11.5,13)))))
            if not small: s.lay(pale, s.shape(ellipse(ix+9, iy+11, 5, 5.6))*.85)
        if style == 'sparkly':
            for x, y, r_ in ((9,-6,5.6),(-7,10,4.4)):
                s.lay(pale, s.shape([(ix+x+np.cos(a)*(r_ if i % 2 == 0 else r_*.42), iy+y+np.sin(a)*(r_ if i % 2 == 0 else r_*.42)) for i, a in enumerate(np.linspace(-np.pi/2, 1.5*np.pi, 11))])*.95)
        f = w/76; edge = ellipse(cx, cy, w, h, turn); s.outline(edge, INK, 1.4, 1, .45)
        P = lambda x, y: (cx+k*(x*np.cos(.13)-y*np.sin(.13)*0+0), cy+y-x*.13*.9)
        if style == 'sleepy':
            q = [P(-38,-2),(*P(-30,-34),*P(0,-34)),(*P(32,-34),*P(40,-2)),(*P(0,-14),*P(-38,-2))]
            s.lay(pale*0+rgb(0xE9B9A2), s.shape(q)*0); s.clip = s.shape(edge); s.lay(rgb(0x7A4A3C), s.shape([(cx-60,cy-60),(cx+60,cy-60),(cx+60,cy-9),(cx,cy-15,cx-60,cy-9),(cx-60,cy-60)])*.38); s.clip = None
            s.strokes([[P(-37,-8),(*P(0,-16),*P(39,-8))]], INK, 4.6, .25, .95, taper=(.3,.1), jitter=.3)
        else:
            lid = [P(-37*f,2),(*P(-30*f,-32*f),*P(2,-34*f)),(*P(32*f,-34*f),*P(39*f,-4))]
            for t in ((3.6,) if small else (5.4,3.6)): s.strokes([lid], INK, t, .25, .95, taper=(.5,.12), jitter=.3)
        lashes = [(6,-33,5,-15,3.0),(19,-29,11,-17,3.5),(29,-21,17,-15,3.8),(37,-10,19,-9,3.7),(39,1,15,1,3.0)]
        if style in ('sparkly','sleepy'): lashes = [(x,y,dx*.82,dy*.82,t*.92) for x,y,dx,dy,t in lashes[1:4]]
        if style == 'inky': lashes = lashes[:4]
        if small: lashes = [(24,-18,9,-7,2.6),(29,-8,10,-3,2.4)]
        for x, y, dx, dy, t in lashes:
            a, b = P(x,y), P(x+dx,y+dy); s.strokes([[a,(a[0]+(b[0]-a[0])*.75,a[1]+(b[1]-a[1])*.25,*b)]], INK, t, .22, .97, taper=(0,.9), jitter=.2)
        if not small:
            for x, y, dx, dy in [(-16,30,-3,7),(-3,33,-1,10),(11,32,3,10),(24,26,7,8)]:
                a, b = (cx+k*x, cy+y), (cx+k*(x+dx), cy+y+dy); s.strokes([[a,b]], INK, 2.2, .35, .85, taper=(0,.8), jitter=.2)

# ---------- hair

def strands(a, b, n, rng, spread=2.2):
    A, B = points(a), points(b); m = 48
    A = A[np.linspace(0,len(A)-1,m).astype(int)]; B = B[np.linspace(0,len(B)-1,m).astype(int)]; out = []
    for i in range(n):
        t = (i+rng.uniform(-.4,.4))/max(1,n-1); u0, u1 = sorted((rng.uniform(0,.45), rng.uniform(.6,1.02)))
        q = lerp(A, B, np.clip(t,0,1)); q = q[int(u0*(m-1)):max(int(u0*(m-1))+6, int(min(1,u1)*(m-1))+1)]
        out.append(q+rng.normal(0, spread*.25, 2))
    return out
def lock(s, outline_, guides, n=60, line=2.0, passes=1):
    m = s.shape(outline_); s.wash(m, MID, wet=.3, grain=.42, edge=.3, wob=1.0)
    keep = s.clip; s.clip = s.wobble(m, 1.0) if keep is None else s.wobble(m, 1.0)*keep
    for a, b in guides:
        s.strokes(strands(a, b, n, s.rng), DARK, 2.0, .55, .7)
        s.strokes(strands(a, b, int(n*.75), s.rng), LIGHT, 1.5, .7, .7)
        s.strokes(strands(a, b, int(n*.2), s.rng), GLINT, 1.5, .8, .65)
    s.clip = keep
    if line: s.outline(outline_, DARK*.8, line, passes, .5)
def fly(s):
    r = s.rng
    for k in (-1, 1):
        s.strokes([[(200+k*r.uniform(4,40),37+r.normal(0,2)),(200+k*r.uniform(100,130),r.uniform(28,40),200+k*r.uniform(150,166),r.uniform(110,150))] for _ in range(4)], DARK, 1.0, .5, .7, taper=(.3,.6))
CAP = [(200,36),(96,30,40,92,46,196),(66,160,92,132,120,112),(200,86,280,112),(308,132,334,160,354,196),(360,92,304,30,200,36)]
def cap(s):
    lock(s, CAP, [([(200,37),(70,40,48,190)],[(200,37),(190,60,190,104)]),([(200,37),(210,60,210,104)],[(200,37),(330,40,352,190)])], 110, 0)
def wisp(s, root, mid, tip, w):
    """A thin piece of hair that ends in a point."""
    (cx,cy),(mx,my),(tx,ty) = root, mid, tip
    q = [(cx-w*.5,cy),(mx-w,my,tx,ty),(mx+w,my+4,cx+w*.5,cy),(cx-w*.5,cy)]
    # It fades in at the root, so it grows out of the hair behind it.
    rows = np.arange(s.px.shape[0], dtype='float32')[:, None]/s.p.s; fade = np.clip((rows-cy-2)/(abs(ty-cy)*.45), 0, 1)
    m = s.shape(q); keep = s.clip; s.clip = fade*np.ones_like(m) if keep is None else fade*keep; s.wash(m, MID, wet=.3, grain=.42, edge=.25, wob=.4); s.clip = s.clip*m
    s.strokes([[(cx+o*w*.4,cy),(mx+o*w*.8,my,tx,ty)] for o in (-.8,.1,.9)], DARK, 1.5, .5, .75); s.strokes([[(cx+o*w*.4,cy),(mx+o*w*.8,my,tx,ty)] for o in (-.35,.5)], LIGHT, 1.3, .6, .75); s.clip = keep
    s.strokes([[(cx-w*.5,cy),(mx-w,my,tx,ty)],[(cx+w*.5,cy),(mx+w,my+4,tx,ty)]], DARK, 1.1, .55, .7, taper=(.6,.5))
@many('fringe', ['wispy','swept','parted','full','back','curly','crop'])
def fringe(s, kind):
    r = np.random.default_rng(12)
    if kind == 'wispy':
        cap(s); xs = np.sort(np.concatenate([np.linspace(116,284,21)+r.normal(0,3.2,21), r.uniform(150,250,5)]))
        for i in r.permutation(len(xs)):
            x = xs[i]; off = (x-200)/84; y = 163+r.uniform(-15,13)+abs(off)**2*13; c = 200+(x-200)*.42
            wisp(s, (c, 54), (x-off*4+r.normal(0,2), 104), (x+off*7+r.normal(0,4.5), y), r.uniform(3.6,6.6))
        s.strokes([[(200+(x-200)*.45,70),(x,112),(x+(x-200)*.10+r.normal(0,6),160+r.uniform(-6,22))][:1]+[(x,108,x+(x-200)*.10+r.normal(0,7),158+r.uniform(-8,24))] for x in r.uniform(112,288,26)], DARK, 1.1, .45, .75, taper=(.2,.7))
        for k in (-1, 1):
            for n in range(4): wisp(s, (200+k*(74+n*7),66+n*5), (200+k*(112+n*9),120), (200+k*(122+n*7+r.normal(0,2)),196+r.uniform(-14,14)), 7.5)
        fly(s)
    elif kind == 'swept':
        L = [(272,36),(110,6,38,100,48,212),(62,190,78,178),(150,176,214,128),(256,96,272,36)]
        R = [(262,40),(326,30,364,104,354,212),(342,184,330,172),(312,112,262,40)]
        lock(s, R, [([(264,40),(362,50,353,208)],[(264,42),(300,110,330,170)])], 90, 1.9)
        lock(s, L, [([(270,37),(54,20,50,208)],[(271,40),(240,140,80,177)])], 190, 1.9)
        for n in range(9):
            t = n/8; wisp(s, (262-t*34,70+t*34), (206-t*50,140+t*20), (120-t*50+r.normal(0,5),182+t*16+r.uniform(-5,7)), 4.6)
        fly(s)
    elif kind == 'parted':
        for k in (-1, 1):
            q = mirror(k, [(194,38),(282,28,358,90,354,212),(340,182,322,168),(262,156,218,116,194,38)])
            lock(s, q, [(mirror(k,[(196,38),(350,50,352,208)]), mirror(k,[(194,40),(230,130,322,166)]))], 120, 1.9)
            for n in range(5): wisp(s, (200+k*(16+n*13),90+n*13), (200+k*(48+n*13),134+n*6), (200+k*(86+n*13),164+n*7+r.uniform(-3,6)), 4.4)
        fly(s)
    elif kind == 'full':
        q = [(200,36),(96,30,40,92,46,200),(66,186,84,174),(120,164,160,166),(200,170,240,166),(280,164,316,174),(334,186,354,200),(360,92,304,30,200,36)]
        lock(s, q, [([(200,37),(66,40,50,198)],[(200,37),(196,90,196,167)]),([(200,37),(204,90,204,167)],[(200,37),(334,40,350,198)])], 150, 1.2)
        for x in np.linspace(84,316,34)+r.normal(0,2,34): wisp(s, (200+(x-200)*.8,120), (x,150), (x+(x-200)*.03+r.normal(0,2),172+r.uniform(-3,8)+abs(x-200)**2*.0007), 4.6)
        fly(s)
    elif kind == 'back':
        q = [(200,34),(100,28,42,90,48,206),(56,150,96,116),(144,84,200,84),(256,84,304,116),(344,150,352,206),(358,90,300,28,200,34)]
        lock(s, q, [([(96,118),(60,150,50,200)],[(200,86),(180,56,150,40)]),([(200,86),(220,56,250,40)],[(304,118),(340,150,350,200)])], 100, 2)
        s.clip = s.shape(q)
        s.strokes([[(x,88+abs(x-200)**2*.0024),(x+(x-200)*.05,74),][:1]+[(x+(x-200)*.1,60,200+(x-200)*1.1,44)] for x in r.uniform(110,290,60)], DARK, 1.6, .55, .7); s.clip = None
        for k in (-1, 1): wisp(s, (200+k*122,150), (200+k*140,190), (200+k*126,232), 4)
    elif kind == 'curly': curls(s, [(200+np.cos(t)*124,166-np.sin(t)*92) for t in np.linspace(.12,np.pi-.12,12)]+[(200+x,104+abs(x)*.12) for x in (-66,-33,0,33,66)], 25, 2)
    else:
        lock(s, [(212,34),(110,18,40,80,52,206),(68,190,74,164),(92,150,104,136),(200,96,300,128),(318,160,328,164),(334,192,348,206),(364,80,300,22,212,34)], [([(222,36),(60,20,56,200)],[(222,36),(190,70,204,110)]),([(222,36),(230,70,254,110)],[(222,36),(350,30,346,200)])], 130, 2)
        for x in np.linspace(92,312,20)+r.normal(0,3,20): wisp(s, (212+(x-212)*.62,76), (x+8,116), (x-6+r.normal(0,4),146+r.uniform(-8,14)), 8)
        s.strokes([[(218,38),(200,14,176,16)],[(222,38),(226,14,248,18)],[(214,38),(186,22,160,28)]], DARK, 2.4, .4, .85, taper=(0,.8)); fly(s)
@many('sides', ['long','thin'])
def sides(s, kind):
    r = np.random.default_rng(3)
    for k in (-1, 1):
        if kind == 'long':
            q = mirror(k, [(300,74),(346,104,353,190),(360,244,342,300),(330,258,327,210),(322,150,284,104),(300,74)])
            lock(s, q, [(mirror(k,[(296,70),(362,120,347,298)]), mirror(k,[(286,96),(320,140,338,298)]))], 60, 1.5)
            for n in range(4): wisp(s, (200+k*(134+n*4),190), (200+k*(134+n*5),240), (200+k*(126+n*7),282+r.uniform(-14,22)), 5)
        else:
            for n in range(3): wisp(s, (200+k*(136+n*4),166), (200+k*(143+n*3),206), (200+k*(131+n*6),244+r.uniform(-14,14)), 4)
def bun(s, x, y, rad=46):
    e = ellipse(x, y, rad*2, rad*1.9)
    lock(s, e, [([(x-rad,y+10),(x-10,y-rad*1.3,x+rad,y)],[(x-rad*.6,y+rad*.8),(x+8,y+10,x+rad*.9,y+rad*.5)])], 46, 2)
    s.strokes([[(x-rad*.5,y+6),(x-6,y-24,x+rad*.45,y-4),(x+rad*.3,y+22,x-6,y+16)]], DARK, 1.8, .5, .8)
def curls(s, where, rad=25, seed=3):
    r = np.random.default_rng(seed)
    for x, y in where: R = rad*r.uniform(.8,1.15); s.wash(s.shape(ellipse(x,y,R*2.05,R*2)), MID, wet=.3, grain=.5, edge=.35, wob=1.5)
    for x, y in where:
        R = rad*r.uniform(.75,1.0); a0 = r.uniform(0,6.3); sg = r.choice([-1,1])
        def spiral(k0, k1, turns):
            t = np.linspace(0,1,46); a = a0+sg*t*turns*6.28; q = R*lerp(k0,k1,t); return np.stack([x+np.cos(a)*q, y+np.sin(a)*q], 1)
        s.strokes([spiral(1.02,.2,1.7)], DARK, 3.6, .5, .85); s.strokes([spiral(.86,.24,1.5)], LIGHT, 2.6, .62, .75); s.strokes([spiral(.66,.3,1.1)], GLINT, 1.6, .7, .55)

BACK = [(52,220),(36,40,200,36),(364,40,348,220),(200,262,52,220)]
def crown(s): lock(s, BACK, [([(200,40),(60,60,60,260)],[(200,40),(340,60,340,260)])], 60, 2)
def curtain(s, right, inner, down):
    """Long hair, drawn as a right half and its mirror image."""
    for k in (-1, 1):
        q = [(200,38)]+right+[(200,right[-1][-1]-8),(200,38)]; lock(s, mirror(k, q), [(mirror(k, [(200,40)]+right[:down]), mirror(k, inner))], 130, 0)
    left = [tuple(400-v if i % 2 == 0 else v for i, v in enumerate(q)) for q in right]
    for q in (right, left): s.strokes([[(200,38)]+q], DARK*.8, 2.2, .5, .95, (0,0)); s.strokes([[(201,37)]+q], DARK*.8, 1.3, .5, .6, (0,0))
def tie(s, x, y): s.wash(s.shape(ellipse(x,y,26,20)), .2, wob=.5); s.outline(ellipse(x,y,26,20), .1, 1.6, 1)
def tail(s, k, pts, ends):
    q = mirror(k, pts); lock(s, q, [(mirror(k, ends[0]), mirror(k, ends[1]))], 80, 2)
def ringlet(s, x, y0, y1, w):
    ys = np.arange(y0, y1, w*.42)
    for i, y in enumerate(ys):
        t = i/max(1,len(ys)-1); ww = w*(1-.32*t**2); q = [(x-ww*.62,y+3),(x-ww*.3,y-ww*.3,x+ww*.62,y-2),(x+ww*.72,y+ww*.5,x+ww*.2,y+ww*.66),(x-ww*.5,y+ww*.6,x-ww*.62,y+3)]
        lock(s, q, [([(x-ww*.6,y+2),(x,y-ww*.2,x+ww*.6,y)],[(x-ww*.5,y+ww*.4),(x,y+ww*.4,x+ww*.6,y+ww*.3)])], 12, 1.4)
def braid(s, k, x, y0, n, w):
    for i in range(n):
        t = i/(n-1); ww = w*(1-.32*t); y = y0+i*w*.62; cx = x+k*4*np.sin(t*2.4)
        for h in (-1, 1):
            q = [(cx+h*ww*.02,y+ww*.75),(cx+h*ww*.62,y+ww*.5,cx+h*ww*.6,y-ww*.12),(cx+h*ww*.3,y-ww*.42,cx-h*ww*.08,y-ww*.1),(cx-h*ww*.02,y+ww*.4,cx+h*ww*.02,y+ww*.75)]
            lock(s, q, [([(cx+h*ww*.5,y-ww*.2),(cx+h*ww*.6,y+ww*.3,cx,y+ww*.7)],[(cx,y-ww*.1),(cx+h*ww*.1,y+ww*.3,cx,y+ww*.6)])], 12, 1.4)
    y = y0+n*w*.62; tie(s, cx, y); q = [(cx-9,y+4),(cx-16,y+24,cx-4,y+36),(cx+6,y+40,cx+12,y+32),(cx+14,y+18,cx+9,y+4),(cx-9,y+4)]; lock(s, q, [([(cx-8,y+4),(cx-10,y+34)],[(cx+8,y+4),(cx+10,y+32)])], 14, 1.4)
@many('hair', ['bob','long','waves','ringlets','pigtails','pony','halfup','buns','curls','puffs','crop'])
def hair(s, style):
    if style == 'bob': curtain(s, [(318,36,372,120,366,226),(364,292,350,322,318,334),(280,346,240,344)], [(200,40),(214,150,216,344)], 2)
    elif style == 'long': curtain(s, [(322,34,370,110,366,230),(364,330,374,430),(330,452,286,440)], [(200,40),(236,180,262,440)], 2)
    elif style == 'waves': curtain(s, [(270,34,330,70),(384,150,362,214),(346,256,376,296),(392,346,350,366),(366,392,330,404),(286,410,264,380)], [(200,40),(236,200,250,390)], 4)
    elif style == 'ringlets':
        crown(s)
        for k in (-1, 1):
            for x, y1, w in ((96,330,40),(156,372,46),(124,402,48)): ringlet(s, 200+k*x, 206, y1, w)
    elif style == 'pigtails':
        crown(s)
        for k in (-1, 1): tail(s, k, [(316,252),(356,250,376,300),(394,360,366,424),(356,404,350,414),(340,402,330,410),(306,340,316,252)], ([(322,254),(396,300,366,422)],[(316,256),(306,350,332,408)])); tie(s, 200+k*126, 258)
    elif style == 'pony':
        tail(s, 1, [(262,34),(330,-6,372,56),(398,130,388,230),(394,290,366,330),(366,300,356,300),(344,296,340,306),(352,200,330,120),(306,70,262,44),(262,34)], ([(264,34),(390,10,368,326)],[(264,44),(350,110,342,304)])); crown(s); tie(s, 274, 44)
    elif style == 'halfup':
        curtain(s, [(322,34,370,110,364,230),(362,310,372,390),(330,412,280,402)], [(200,40),(236,180,258,402)], 2); bun(s, 200, 30, 30)
    elif style == 'buns': bun(s, 86, 72); bun(s, 314, 72); crown(s)
    elif style == 'curls': curls(s, [(200+np.cos(t)*150,186-np.sin(t)*(138 if np.sin(t)>0 else 90)) for t in np.linspace(-.75,np.pi+.75,17)], 36, 1)
    elif style == 'puffs':
        for k in (-1, 1): curls(s, [(200+k*(126+np.cos(t)*28),62+np.sin(t)*26) for t in np.linspace(0,6.28,8)[:-1]]+[(200+k*126,62)], 23, 4+k)
        crown(s)
    elif style == 'crop': crown(s)
@part('over-braids')
def over(s):
    for k in (-1, 1): braid(s, k, 200+k*112, 270, 6, 44)
@part('shaved')
def shaved(s):
    q = [(66,190),(54,64,200,62),(346,64,334,190),(326,150,300,130),(200,104,100,130),(74,150,66,190)]
    s.wash(s.shape(q), MID, wet=.2, grain=.5, edge=.15, wob=1.5, alpha=.82); s.clip = s.shape(q); r = s.rng
    dots = list(zip(r.uniform(56,344,900), r.uniform(60,190,900)))
    s.strokes([[(x,y),(x+(x-200)*.02,y+4)] for x, y in dots[:600]], DARK, 1.4, .4, .7); s.strokes([[(x,y),(x+(x-200)*.02,y+4)] for x, y in dots[600:]], LIGHT, 1.2, .4, .5); s.clip = None

# ---------- clothes. The hem is at 432, so the same top works at a table, on a cushion and out walking.

TOP = [(168,316),(140,322,130,348),(120,390,116,428),(200,444,284,428),(280,390,270,348),(260,322,232,316),(200,336,168,316)]
ROBES = ('kimono','indigo','moonrobe')
@part('neck')
def neck(s):
    s.wash(s.shape([(182,288),(182,326),(218,326),(218,288),(182,288)]), MID, edge=.05); s.glow(200, 302, 50, 24, .16, .6)
@many('top', ['knit','robe'])
def top(s, kind):
    s.wash(s.shape(TOP), MID, wet=.13, grain=.16, edge=.22); s.clip = s.wobble(s.shape(TOP), 1.2)
    if kind == 'knit':
        s.strokes([[(x,330+abs(x-200)*.1),(x+(x-200)*.10,390,x+(x-200)*.18,440)] for x in range(130,275,9)], .3, 1.6, .7, .55)
        s.strokes([[(112,424),(200,440,288,424)]], .3, 1.6, .6, .7)
    s.clip = None; s.outline(TOP, EDGE, 1.8, 2, .4)
def sleeve(s, a, cuff):
    s.wash(s.shape(a), MID, wet=.13, grain=.16, edge=.24); s.outline(a, EDGE, 1.8, 2, .4)
    s.strokes([cuff], EDGE, 1.2, .5, .7)
SLEEVE = [(264,336),(294,356,296,412),(292,436,262,438),(234,440,228,424),(230,410,250,408),(258,390,250,362),(264,336)]
DOWN = [(262,334),(296,346,306,392),(310,412,296,418),(280,420,276,404),(268,380,254,368),(262,334)]
HOLD = [(262,336),(300,352,298,384),(292,404,262,392),(236,378,226,352),(232,336,246,342),(258,356,264,356),(262,346,262,336)]
WAVE = [(262,336),(284,342,300,326),(316,306,322,286),(334,282,344,294),(340,332,312,362),(290,382,258,372),(262,336)]
@many('arms', ['rest','down','hold','wave'])
def arms(s, pose):
    for k in (-1, 1):
        a, cuff = {'rest': (SLEEVE, [(272,404),(262,398,252,408)]), 'down': (DOWN, [(280,402),(292,408,304,400)]),
                   'hold': (HOLD, [(240,360),(236,350,242,344)]), 'wave': (WAVE, [(318,294),(330,292,340,300)])}[pose if not (pose == 'wave' and k == -1) else 'rest']
        sleeve(s, mirror(k, a), mirror(k, cuff))
HANDS = {'rest': (230,425), 'down': (290,424), 'hold': (222,342), 'wave': (334,278)}
def hand(s, k, x, y, lines=True):
    h = ellipse(200+k*(x-200), y, 27, 23); s.wash(s.shape(h), MID, edge=.12, wob=.6); s.outline(h, EDGE, 1.6, 1, .4)
    if lines: s.strokes([[(200+k*(x-208),y+3),(200+k*(x-204),y+9)],[(200+k*(x-201),y+5),(200+k*(x-198),y+10)]], EDGE, 1.1, .4, .7)
@many('hands', ['rest','down','hold','wave','writeA','writeB'])
def hands(s, pose):
    if pose.startswith('write'):
        dx, dy = (0,0) if pose == 'writeA' else (6,-2)
        hand(s, 1, 230, 425); hand(s, -1, 230-dx, 425+dy); return
    for k in (-1, 1): hand(s, k, *HANDS[pose if not (pose == 'wave' and k == -1) else 'rest'], lines=pose != 'wave')
@many('pencil', ['A','B'])
def pencil(s, n):
    dx, dy = (0,0) if n == 'A' else (6,-2); T = lambda p: shift(p, dx, dy)
    q = T([(158,436),(133,372),(141,368),(166,431),(164,441),(158,436)]); s.wash(s.shape(q), 0xE8B34B, edge=.3, wob=.3); s.outline(q, INK, 1.2, 1, .4)
    q = T([(133,372),(130,363),(138,360),(141,368),(133,372)]); s.wash(s.shape(q), 0xE58A98, wob=.2); s.outline(q, INK, 1.1, 1, .4)
@many('legs', ['stand','stepA','stepB','sit'])
def legs(s, pose):
    if pose == 'sit':
        for k in (-1, 1):
            q = mirror(k, [(206,424),(256,420,262,440),(262,462,236,462),(208,462,204,446),(206,424)])
            s.wash(s.shape(q), MID, edge=.12); s.outline(q, EDGE, 1.6, 1, .4)
        return
    for k in (-1, 1):
        up = 7 if (pose == 'stepA' and k == -1) or (pose == 'stepB' and k == 1) else 0
        q = mirror(k, [(212,424),(238,424),(236,462-up),(214,462-up),(212,424)]); s.wash(s.shape(q), MID, edge=.12); s.outline(q, EDGE, 1.6, 1, .4)
@many('shoes', ['stand','stepA','stepB','sit'])
def shoes(s, pose):
    for k in (-1, 1):
        up = 7 if (pose == 'stepA' and k == -1) or (pose == 'stepB' and k == 1) else 0
        q = ellipse(200+k*(27 if pose != 'sit' else 36), (464-up) if pose != 'sit' else 456, 36 if pose != 'sit' else 34, 22 if pose != 'sit' else 34)
        s.wash(s.shape(q), 0x8A5A48, edge=.3); s.outline(q, INK, 1.6, 1, .4)
        if pose != 'sit': s.strokes([[(200+k*14,456-up),(200+k*27,450-up,200+k*40,456-up)]], 0xF3E3CF, 2, .4, .9)

# ---------- details that keep their own colours

def tone(v, d): return mix(v, 0x4A1D16 if d < 0 else 0xFFF8EE, abs(d))
def blob(s, p, v, w=1.4, line=None, edge=.22, wob=.7):
    s.wash(s.shape(p), v, wet=.2, edge=edge, wob=wob)
    if w: s.outline(p, line if line is not None else tone(v, -.65) if isinstance(v, int) else INK, w, 1, .42)
def place(p, x, y, k=1, turn=0):
    c, n = np.cos(turn)*k, np.sin(turn)*k
    return [tuple(w for i in range(0,len(q),2) for w in (x+q[i]*c-q[i+1]*n, y+q[i]*n+q[i+1]*c)) for q in p]
def bow(s, x, y, k, v=0xF2A3B5, turn=.2):
    for p in ([(0,4),(-10,24,-18,36),(-10,38,-5,34),(4,20,3,5),(0,4)],[(0,4),(8,24,20,34),(12,38,6,36),(-2,20,-2,5),(0,4)],
              [(0,0),(-14,-24,-34,-20),(-42,-2,-32,16),(-14,16,0,0)],[(0,0),(14,-24,34,-20),(42,-2,32,16),(14,16,0,0)],ellipse(0,0,14,15)): blob(s, place(p,x,y,k,turn), v)
    s.strokes([place(p,x,y,k,turn) for p in ([(-6,-1),(-18,-6,-26,-4)],[(6,-1),(18,-6,26,-4)],[(-6,3),(-16,5,-24,8)],[(6,3),(16,5,24,8)])], tone(v,-.6), 1.1, .5, .7)
def blossom(s, x, y, k, v=0xF4A9BA, turn=0):
    for i in range(5): blob(s, place([(0,2),(-15,-8,-9,-24),(-4,-20,0,-20),(4,-20,9,-24),(15,-8,0,2)],x,y,k,turn+i*2*np.pi/5), v, 1.1)
    blob(s, ellipse(x,y,10*k,10*k), 0xF0C25A, 1)
def star(s, x, y, k, v, w=1.2):
    blob(s, [(x+np.cos(a)*k*(10 if i%2==0 else 4.6), y+np.sin(a)*k*(10 if i%2==0 else 4.6)) for i, a in enumerate(np.linspace(-np.pi/2,1.5*np.pi,11))], v, w)
def leaf(s, x, y, k, turn, v=0x8FA968): blob(s, place([(0,0),(-9,-10,0,-22),(9,-10,0,0)],x,y,k,turn), v, 1.1)

@many('tie', ['bow','clips','headband','ribbons'])
def tied(s, kind):
    def b(x, y, k, turn): 
        for p in ([(0,4),(-10,24,-18,36),(-10,38,-5,34),(4,20,3,5),(0,4)],[(0,4),(8,24,20,34),(12,38,6,36),(-2,20,-2,5),(0,4)],[(0,0),(-14,-24,-34,-20),(-42,-2,-32,16),(-14,16,0,0)],[(0,0),(14,-24,34,-20),(42,-2,32,16),(14,16,0,0)],ellipse(0,0,14,15)):
            q = place(p,x,y,k,turn); s.wash(s.shape(q), MID, wet=.25, edge=.3, wob=.6); s.outline(q, EDGE, 1.4, 1, .4)
        s.strokes([place(p,x,y,k,turn) for p in ([(-6,-1),(-18,-6,-26,-4)],[(6,-1),(18,-6,26,-4)],[(-6,3),(-16,5,-24,8)],[(6,3),(16,5,24,8)])], DARK, 1.1, .5, .7)
    if kind == 'bow': b(300, 96, .95, .2)
    elif kind == 'ribbons': b(82, 262, .7, -.2); b(318, 262, .7, .2)
    elif kind == 'clips':
        for x, y, t in ((112,112,-.62),(124,132,-.55)):
            q = place([(-26,-6),(0,-13,24,-8),(32,0,24,7),(0,10,-26,5),(-32,0,-26,-6)],x,y,1,t); s.wash(s.shape(q), MID, wet=.2, edge=.3, wob=.4); s.outline(q, EDGE, 1.5, 1, .4)
            s.strokes([place([(-20,-1),(0,-6,20,-1)],x,y,1,t)], GLINT, 2, .4, .9)
    else:
        for w, c in ((17,EDGE),(13,MID)): s.strokes([[(50,152),(200,-34,350,152)]], c, w, .2, 1, (0,0), .2)
        s.strokes([[(54,146),(200,-37,346,146)]], LIGHT, 3, .6, .8, (0,0), .2)
@many('wear', ['blossom','glasses','ears','headphones','stars','goldStar','crown','straw','beret','earmuffs'])
def wear(s, kind):
    if kind == 'blossom': blossom(s, 304, 104, 1.15, turn=.3); blossom(s, 334, 134, .66, 0xF9C6D0)
    elif kind == 'glasses':
        for k, cx, cy in EYES:
            s.outline(ellipse(cx, cy, 104, 94), 0x5C4030, 4.2, 2, .25); s.strokes([[(cx-34,cy-16),(cx-26,cy-34,cx-8,cy-38)]], 0xFFFFFF, 2.4, .5, .7)
            s.strokes([[(200+k*116,cy-8),(200+k*134,cy-14)]], 0x5C4030, 4, .25)
        s.strokes([[(188,200),(200,190,212,200)]], 0x5C4030, 4, .25)
    elif kind == 'ears':
        for k in (-1, 1):
            blob(s, mirror(k,[(264,54),(300,-4,322,8),(350,30,344,104),(310,60,264,54)]), 0xFBF1E2, 2); blob(s, mirror(k,[(290,48),(308,16,318,22),(334,42,332,78),(314,54,290,48)]), 0xF3AEB6, 0)
    elif kind == 'headphones':
        s.strokes([[(52,196),(40,18,200,16),(360,18,348,196)]], INK, 17, .12, 1, (0,0), .2); s.strokes([[(52,196),(40,18,200,16),(360,18,348,196)]], 0xF7EBD8, 12, .3, 1, (0,0), .2)
        for k in (-1, 1): blob(s, mirror(k,[(330,170),(374,164,378,214),(376,262,334,258),(322,214,330,170)]), 0xE98DA0, 2); blob(s, ellipse(200+k*152,214,18,46), 0xF8C3CC, 1.2)
    elif kind == 'stars': star(s, 300, 92, 2.0, 0xF3C75A); star(s, 330, 124, 1.25, 0xF3AEBE); star(s, 268, 70, 1.1, 0x9CC4DA)
    elif kind == 'goldStar':
        s.strokes([[(66,118),(200,26,334,118)]], 0x8F6230, 8, .2, 1, (0,0)); s.strokes([[(66,118),(200,26,334,118)]], 0xF0C765, 5, .35, 1, (0,0))
        star(s, 200, 56, 3.4, 0xF2C444, 1.8); star(s, 136, 74, 1.4, 0xF7DC8C); star(s, 264, 74, 1.4, 0xF7DC8C)
    elif kind == 'crown':
        s.strokes([[(58,132),(200,24,342,132)]], 0x7F9A5C, 5, .4, 1, (0,0))
        for x, y, t in ((76,108,-1.2),(124,72,-.7),(276,72,.7),(324,108,1.2),(164,62,-.3),(236,62,.3)): leaf(s, x, y, 1.4, t)
        for x, y, k in ((200,64,1.25),(150,74,.95),(250,74,.95),(108,96,.85),(292,96,.85),(76,126,.62),(324,126,.62)): blossom(s, x, y, k, 0xF4A9BA if k > .9 else 0xF8D3B0, x)
    elif kind == 'straw':
        blob(s, [(10,116),(30,66,110,70),(290,70),(370,66,390,116),(330,140,200,104),(70,140,10,116)], 0xEBCB86, 2)
        blob(s, [(94,88),(92,2,200,2),(308,2,306,88),(200,108,94,88)], 0xF0D598, 2)
        s.strokes([[(20+i*18,112-abs(i-10)*1.2),(40+i*16,82)] for i in range(20)]+[[(100+i*20,84),(110+i*18,40,140+i*12,10)] for i in range(11)], 0xB98F4C, 1.2, .6, .7)
        blob(s, [(94,88),(94,62),(200,84,306,62),(306,88),(200,110,94,88)], 0xDE8590, 1.6); blossom(s, 286, 78, .9, 0xFBE9D4)
    elif kind == 'beret':
        blob(s, [(72,104),(20,66,86,24),(160,-16,250,8),(364,24,346,92),(270,70,200,74),(128,78,72,104)], 0xB2505F, 2.2)
        s.strokes([[(200,6),(198,-6,212,-6)]], 0x7D3340, 7, .3, 1, (0,0)); s.strokes([[(90+i*9,92-i*1.4),(110+i*8,40,180+i*4,12)] for i in range(18)], 0xD98893, 1.3, .7, .6); leaf(s, 300, 74, 1.2, .5, 0xC98A4A); blob(s, ellipse(286,76,15,15), 0xF0C25A)
    elif kind == 'earmuffs':
        s.strokes([[(56,200),(40,20,200,18),(360,20,344,200)]], INK, 11, .15, 1, (0,0), .2); s.strokes([[(56,200),(40,20,200,18),(360,20,344,200)]], 0x9FC3D6, 7, .3, 1, (0,0), .2)
        for k in (-1, 1):
            for x, y in ((330,196),(352,190),(326,226),(354,228),(340,244),(342,180),(340,212)): blob(s, ellipse(200+k*(x-200),y,38,38), 0xFDF8F0, 0, edge=.12)
            s.outline(ellipse(200+k*140,212,72,88), 0xB59F98, 2, 2, .6)

ALWAYS = ['peach','mint','blue','kimono','sailor','indigo','honey','berry','strawberry','night','cloud','cardigan','stripes','maple','snowflake','moonrobe']
@many('outfit', ALWAYS)
def outfit(s, o):
    cream = 0xFFF6E6
    def collar(v=cream):
        for k in (-1, 1): blob(s, mirror(k,[(200,330),(210,352,236,346),(248,330,234,314),(216,326,200,330)]), v)
    def neckband(v): blob(s, [(166,316),(200,340,234,316),(232,308),(200,322,168,308),(166,316)], v)
    s.clip = s.wobble(s.shape(TOP), 1.2)
    if o == 'stripes':
        s.strokes([[(108,y),(200,y+16,292,y)] for y in (350,370,390,410,430)], 0x5F87A6, 6, .4, .95, (0,0))
    if o == 'strawberry': s.strokes([[(x,y),(x+1,y+5)] for x,y in ((146,356),(172,372),(200,360),(228,374),(254,356),(140,392),(166,406),(196,396),(226,408),(256,394))], 0xFFF0BE, 3.4, .2, .95)
    if o == 'night':
        for x,y,k in ((150,372,.9),(236,390,1.1),(184,408,.6),(256,358,.55),(206,366,.5)): star(s, x, y, k, 0xF6DE8E, 0)
    if o == 'cloud':
        for x,y in ((156,376),(232,396),(196,366)):
            for dx,dy,r_ in ((-8,2,15),(8,2,15),(0,-4,17)): blob(s, ellipse(x+dx,y+dy,r_,r_*.8), 0xFDFBF4, 0, edge=.05)
    if o == 'snowflake':
        s.strokes([[(116,362),(200,378,284,362)],[(112,412),(200,428,288,412)]], 0xFDFBF4, 3, .4, .95, (0,0))
        s.strokes([[(x-np.cos(a)*9,391+(1-abs(x-200)/90)*8-np.sin(a)*9),(x+np.cos(a)*9,391+(1-abs(x-200)/90)*8+np.sin(a)*9)] for x in (146,182,218,254) for a in (0,1.05,2.1)], 0xFDFBF4, 2.2, .35, .95, (0,0))
    if o in ROBES:
        c = {'kimono': cream, 'indigo': 0xE4DCC8, 'moonrobe': 0xF3DD9A}[o]; belt = {'kimono': 0xEABF5C, 'indigo': 0xB2505F, 'moonrobe': 0xEDB3C4}[o]
        s.strokes([[(238,314),(214,346,176,374)]], c, 13, .25, 1, (0,0)); s.strokes([[(162,314),(190,350,228,378)]], c, 14, .25, 1, (0,0))
        s.strokes([[(155,318),(184,354,222,384)],[(170,312),(197,346,235,372)]], 0x6B3A2C, 1.3, .4, .8, (0,0))
        blob(s, [(108,376),(200,392,292,376),(292,404),(200,420,108,404),(108,376)], belt, 1.6); s.strokes([[(108,390),(200,406,292,390)]], tone(belt,-.4), 2.4, .4, .9, (0,0))
        if o == 'moonrobe': blob(s, ellipse(200,398,22,22), 0xF6E2A0); star(s, 246, 356, .8, 0xF6E2A0, 0); star(s, 146, 356, .7, 0xF6E2A0, 0); star(s, 254, 418, .6, 0xF6E2A0, 0)
        elif o == 'kimono': blossom(s, 254, 356, .55, 0xFDE3E6); blossom(s, 142, 352, .45, 0xFDE3E6); blossom(s, 156, 422, .5, 0xFDE3E6)
        else: s.strokes([[(x-5,y),(x,y-5,x+5,y)] for x in range(120,284,18) for y in (352,364,418,428)], 0xE4DCC8, 1.5, .5, .7)
    s.clip = None
    if o in ('cardigan','maple'):
        blob(s, [(168,314),(200,376,232,314),(200,334,168,314)], cream); c = 0xD98C9B if o == 'cardigan' else 0x8E4A2B
        s.strokes([[(200,376),(200,434)]], tone(c,-.5), 1.8, .4, .9, (0,0)); s.strokes([[(166,314),(198,378)],[(234,314),(202,378)]], c, 6, .3, 1, (0,0))
        for y in (392,412): blob(s, ellipse(209,y,8,8), cream, 1)
        if o == 'cardigan': blossom(s,150,378,.55); blossom(s,250,378,.55); blossom(s,166,412,.4)
        else: leaf(s,152,394,1.1,-.5,0xE2AE4E); leaf(s,250,394,1.1,.5,0xE2AE4E); leaf(s,172,420,.9,.3,0xE2AE4E)
    elif o in ('mint','honey','night'):
        v = {'mint': 0x9DB79A, 'honey': 0xE2B25C, 'night': 0x5A5E88}[o]
        for k in (-1, 1): blob(s, mirror(k,[(200,340),(222,350,250,334),(254,318,232,306),(224,326,200,340)]), v, 1.6)
        s.strokes([mirror(k,[(212,344),(214,356,211,372)]) for k in (-1,1)], cream, 3, .3, .95, (0,.2))
    elif o in ('peach','berry'): collar(); blob(s, ellipse(200,350,7,7), 0xF0D79A, 1); blob(s, ellipse(200,368,7,7), 0xF0D79A, 1)
    elif o == 'cloud': collar(0xFDFBF4); blob(s, ellipse(200,350,8,8), 0xF3DD9A, 1)
    elif o == 'blue': neckband(0x8FA9C4); s.strokes([[(172,319),(200,340,228,319)]], 0x4F6B88, 1.2, .5, .7)
    elif o == 'snowflake': neckband(0xFDFBF4)
    elif o == 'stripes': neckband(0xFDF4E2); bow(s, 200, 340, .55, 0xD66A72, 0)
    elif o == 'strawberry':
        for t in np.linspace(-1.2,1.2,7): leaf(s, 200+np.sin(t)*30, 326+np.cos(t)*3, 1.2, np.pi+t*-.6)
        neckband(0x9DB178)
    elif o == 'sailor':
        for k in (-1, 1):
            q = mirror(k,[(200,356),(224,340,240,312),(262,322,266,342),(240,362,200,356)]); blob(s, q, 0x4A5F7E, 1.6); s.strokes([mirror(k,[(206,352),(236,354,258,340)])], cream, 1.8, .3, .9, (0,0))
        bow(s, 200, 358, .55, 0xD66A72, 0)

GREY = ('hair','fringe','sides','over','shaved','iris','head','neck','top','arms','hands','legs','tie')
def make(name):
    f, args = PARTS[name]; s = Sheet(); f(s, *args)
    if name.split('-')[0] in GREY:
        a = s.px[..., 3]; g = np.where(a > 1e-4, s.px[..., 0]/np.maximum(a, 1e-4), .5)
        im = Image.fromarray((np.clip(np.stack([g, a], 2), 0, 1)*255+.5).astype('uint8'), 'LA').convert('RGBA')
    else: im = s.image()
    # Colour under clear pixels must not leak in when it is made smaller.
    p = np.asarray(im, 'float32')/255; p = np.concatenate([p[..., :3]*p[..., 3:], p[..., 3:]], 2)
    q = cv2.resize(p, (600, 720), interpolation=cv2.INTER_AREA); al = q[..., 3:]
    q = np.concatenate([np.where(al > .002, q[..., :3]/np.maximum(al, .002), 0), np.where(al > .002, al, 0)], 2)
    out = Image.fromarray((np.clip(q, 0, 1)*255+.5).astype('uint8'), 'RGBA')
    if name.split('-')[0] in GREY: out = out.convert('LA')
    out.save(OUT/f'{name}.png'); return name

if __name__ == '__main__':
    OUT.mkdir(exist_ok=True); wanted = [n for n in PARTS if not sys.argv[1:] or any(n.startswith(a) for a in sys.argv[1:])]
    with Pool(4) as pool: print(len(list(pool.imap_unordered(make, wanted))), 'parts')
