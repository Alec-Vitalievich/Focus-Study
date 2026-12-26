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
EYES = ((-1,126,206),(1,274,206))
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
    s.clip = np.minimum.reduce([s.shape(p) for p in HEADS])
    for k in (-1, 1):
        s.glow(200+k*80, 259, 104, 58, 0xEC6E7C, .68, -k*.12); s.glow(200+k*86, 262, 60, 32, 0xE75E70, .45)
    s.glow(200, 236, 84, 44, 0xEC6E7C, .58); s.clip = None
@part('freckles')
def freckles(s):
    r = np.random.default_rng(5); spot = rgb(0x9C4A3A)
    for k in (-1, 1):
        for _ in range(9): s.lay(spot, s.shape(ellipse(200+k*(82+r.normal(0,19)), 263+r.normal(0,8), 2.5, 2.3))*.66)
    for _ in range(6): s.lay(spot, s.shape(ellipse(200+r.normal(0,16), 229+r.normal(0,4), 2.4, 2.2))*.6)
@many('brows', ['soft','worried','straight'])
def brows(s, kind):
    for k, cx, cy in EYES:
        out, mid, inn = {'soft': (-50,-59,-56), 'worried': (-46,-56,-62), 'straight': (-58,-57,-49)}[kind]
        s.strokes([[(cx+k*4,cy+out),(cx-k*12,cy+mid,cx-k*30,cy+inn)]], INK, 1.9, .4, .85, taper=(.4,.4))
@many('mouth', ['pout','smile','open','chew','grin','cat'])
def mouth(s, kind):
    s.strokes([[(195,240),(195.5,231,200,231),(204.5,231,205,240)]], LINE, 1.8, .3, .9, (.1,.1), .15)
    pen = lambda q: s.strokes([q], 0x5A2A22, 2.9, .2, .97, (.25,.25), .15)
    if kind == 'pout': pen([(193.5,268),(196,261.5,200,261.5),(204,261.5,206.5,268)])
    elif kind == 'smile': pen([(190,261),(200,270,210,261)])
    elif kind == 'cat': pen([(189,261),(194,269,200,262)]); pen([(200,262),(206,269,211,261)])
    elif kind == 'open': o = ellipse(200, 266, 13, 12); s.wash(s.shape(o), 0x7E2F30, wob=.3); s.outline(o, 0x5A2A22, 1.5, 1)
    elif kind == 'grin':
        o = [(188,260),(200,264,212,260),(210,278,200,278),(190,278,188,260)]; s.wash(s.shape(o), 0x7E2F30, wob=.3); s.clip = s.shape(o)
        s.lay(rgb(0xE58A8C), s.shape(ellipse(200,279,14,9))); s.clip = None; s.outline(o, 0x5A2A22, 1.6, 1)
    else: pen([(191,265),(196,260,200,265),(204,270,209,264)]); s.glow(152, 268, 40, 26, 0xE9707C, .3)

# Big almond eyes that slope towards the nose. The iris is a dark crayon scribble that touches the inner corner.
# The pupils sit together there. The other directions are for eyes that look elsewhere.
GAZE = {'together': (14,-3), 'left': None, 'right': None, 'down': (4,8), 'ahead': (0,-1)}
OPEN = ('sparkly','lashes','dot','inky','sleepy')
def almond(k, cx, cy, f=1, grow=0):
    """The left eye, or its mirror image."""
    a, g = -k*f, 1+grow/40; P = lambda *v: tuple((cx+a*n*g if i % 2 == 0 else cy+n*f*g) for i, n in enumerate(v))
    return [P(-43,1), P(-43,-23,-26,-36,-5,-36), P(16,-36,35,-14,43,11), P(41,27,22,35,2,35), P(-24,35,-43,22,-43,1)]
def scale(style): return .72 if style == 'dot' else 1
def iris_at(k, cx, cy, style, gaze):
    f = scale(style); x, y = GAZE[gaze] or (0, -1)
    if gaze in ('left', 'right'): return cx+(-14 if gaze == 'left' else 14)*f, cy-f, -k*.2, f
    return cx-k*x*f, cy+y*f, -k*(.42 if gaze == 'together' else .2), f
@many('white', OPEN)
def white(s, style):
    for k, cx, cy in EYES:
        q = almond(k, cx, cy, scale(style)); m = s.shape(q); s.lay(rgb(0xFFFDF8), m); s.clip = m
        s.glow(cx, cy-34, 90, 26, 0xC2B0A8, .35); s.clip = None
@many('iris', [f'{a}-{b}' for a in OPEN for b in GAZE])
def iris(s, kind):
    style, gaze = kind.split('-'); r = s.rng
    for k, cx, cy in EYES:
        ix, iy, turn, f = iris_at(k, cx, cy, style, gaze); w, h = 57*f, 64*f; o = ellipse(ix, iy, w, h, turn)
        eye = s.shape(almond(k, cx, cy, f, -1.2)); m = s.wobble(s.shape(o), .7); p = s.p
        # A crayon edge: rough where the paper shows through.
        soft = cv2.GaussianBlur(m, (0,0), 1.1*p.s); m = np.clip((soft-.5+(p.tooth-.5)*.55)*6+.5, 0, 1); s.clip = eye
        s.lay(rgb(.25), m*.98); s.clip = eye*m
        def scribble(n, v, width, rough, alpha):
            lines = []
            for _ in range(n):
                a = r.uniform(-.5,.5)*w; b = r.uniform(-.5,.5)*h; d = r.uniform(.25,.6)*h
                lines.append([(ix+a-k*3,iy+b-d*.5),(ix+a+r.uniform(-5,5),iy+b,ix+a+k*3,iy+b+d*.5)])
            s.strokes(lines, v, width, rough, alpha)
        scribble(46, .48, 1.7, .7, .7); scribble(60, .10, 2.4, .5, .75); s.glow(ix, iy-h*.36, w*1.1, h*.6, .05, .7)
        if style == 'lashes': s.glow(ix-k*4, iy+h*.3, w*.8, h*.36, .62, .5)
        s.clip = None
def lash(s, a, d, length, width, curl):
    """One lash: thick at the lid, curved, and pointed."""
    d = np.array(d)/np.hypot(*d); n = np.array((-d[1], d[0])); a = np.array(a)-d*1.5; tip = a+d*length+n*curl; mid = a+d*length*.55-n*curl*.25
    q = [tuple(a+n*width/2), (*(mid+n*width*.36), *tip), (*(mid-n*width*.36), *(a-n*width/2)), tuple(a+n*width/2)]
    m = s.shape(q); s.lay(rgb(INK), m*(.80+.2*np.clip((s.p.tooth-.2)*5, 0, 1)))
@many('lids', [f'{a}-{b}' for a in OPEN for b in GAZE]+['happy','closed'])
def lids(s, kind):
    for k, cx, cy in EYES:
        if kind in ('happy', 'closed'):
            up = kind == 'happy'; c = lambda t: np.array((cx+k*(74*t-37), cy+(10-34*(1-(2*t-1)**2) if up else 2+20*(1-(2*t-1)**2))))
            arc = np.array([c(t) for t in np.linspace(0,1,40)])
            for w in (4.8, 3.2): s.strokes([arc], INK, w, .25, .95, taper=(.3,.3))
            for t in (.6,.75,.88,.99): lash(s, c(t), (k*(t-.35)*1.5, -1 if up else 1), 15, 4.6, k*(3 if up else -3))
            continue
        style, gaze = kind.split('-'); f = scale(style); ix, iy, turn, _ = iris_at(k, cx, cy, style, gaze); pale = rgb(0xFFFDF6)
        q = almond(k, cx, cy, f); edge = points(q, 1.5); n = len(edge); mid = np.array((cx, cy)); eye = s.shape(almond(k, cx, cy, f, -1.5)); s.clip = eye
        if style == 'sparkly':
            for x, y, r_ in ((9,-10,7.2),(-10,12,6.4)):
                s.lay(pale, s.shape([(ix-k*x+np.cos(a)*(r_ if i % 2 == 0 else r_*.34), iy+y+np.sin(a)*(r_ if i % 2 == 0 else r_*.34)) for i, a in enumerate(np.linspace(-np.pi/2+.12, 1.5*np.pi+.12, 9))])*.96)
            for x, y, d in ((-8,-15,3),(16,4,3.2),(1,0,1.8),(4,19,1.8),(-17,-2,1.8),(-2,-24,1.6)): s.lay(pale, s.shape(ellipse(ix-k*x, iy+y, d, d))*.92)
        elif style in ('lashes','dot','sleepy'): s.lay(pale, s.shape(ellipse(ix+5*f, iy-11*f, 8*f, 9.5*f)))
        s.clip = None
        s.outline(q, INK, 1.5, 1, .35, alpha=.85)
        # The lid is heaviest above the outer half.
        at = lambda t: edge[int(np.clip(t, 0, 1)*(n-1))]
        lid = np.concatenate([edge[int(.955*n):], edge[:int(.46*n)]])
        if style == 'sleepy':
            s.clip = eye; s.lay(rgb(0x6B3F35), s.shape([(cx-60,cy-60),(cx+60,cy-60),(cx+60,cy-3),(cx,cy-13,cx-60,cy-3),(cx-60,cy-60)])*.5); s.clip = None
            lid = np.array([(cx+k*(43-86*t), cy-3-14*np.sin(t*2.6)+t*t*12) for t in np.linspace(0,1,50)]); s.strokes([lid], INK, 5.4, .2, .97, (.25,.5), .2)
        else:
            for w in (5.6*f, 3.6*f): s.strokes([lid], INK, w, .2, .97, (.22,.75), .25)
        def out(p): v = np.array(p)-mid; return v/np.hypot(*v)
        upper = ((-.035,.0,16,5.2),(.02,.05,20,5.8),(.075,.1,21,6.0),(.13,.12,20,5.8),(.19,.1,17,5.2)) if style != 'dot' else ((.03,.05,11,4),(.10,.1,11,4))
        if style == 'inky': upper = upper[1:]
        if style == 'sleepy':
            for t, L in ((.02,17),(.13,18),(.26,16)): p = lid[int(t*49)]; lash(s, p, (k*(1-t*1.6), -.45-t), L, 5.4, -k*5)
        else:
            for t, lean, L, w in upper: p = at(t % 1); v = out(p); lash(s, p, (v[0]+k*lean, v[1]-.12), L, w, -k*5)
        for i, t in enumerate(np.linspace(.62, .90, 7 if style in ('sparkly','lashes') else 5)):
            if style == 'dot': break
            p = at(t); v = out(p); L = 8+7*np.sin((t-.55)/.4*np.pi*.72); lash(s, p, (v[0], v[1]), L, 3.3, k*2.4)

# ---------- hair

def strands(a, b, n, rng, span=(0,1), short=.55):
    """Lines that flow from one guide to the other, so they follow the shape of the hair."""
    A, B = points(a), points(b); m = 64
    A = A[np.linspace(0,len(A)-1,m).astype(int)]; B = B[np.linspace(0,len(B)-1,m).astype(int)]; out = []
    for i in range(n):
        t = np.clip((i+rng.uniform(-.5,.5))/max(1,n-1), 0, 1); L = rng.uniform(short, 1)*(span[1]-span[0]); u0 = span[0]+rng.uniform(0, span[1]-span[0]-L*.96)
        t = np.clip(t+np.linspace(0, rng.normal(0,.03), m)[:, None], 0, 1); q = lerp(A, B, t); a0, a1 = int(u0*(m-1)), int(min(1,u0+L)*(m-1))+1
        out.append(q[a0:max(a0+5, a1)])
    return out
def crayon(s, m, soft=1.6):
    """Turns a clean edge into one drawn with the side of a crayon."""
    b = cv2.GaussianBlur(s.wobble(m, 1), (0,0), soft*s.p.s); return np.clip((b-.5+(s.p.tooth-.5)*.7)*5+.5, 0, 1)
def lock(s, outline_, guides, n=60, line=2.0, passes=1, sheen=(.22,.5)):
    m = crayon(s, s.shape(outline_)); keep = s.clip; full = m if keep is None else m*keep
    t = (s.p.bloom-.5)*.12+(s.p.tooth-.5)*.10; s.lay((np.full(m.shape, .42, 'float32')+t)[..., None], full); s.clip = full
    for a, b in guides:
        s.strokes(strands(a, b, int(n*1.5), s.rng), DARK*.7, 1.7, .45, .72, (.3,.3), .25)
        s.strokes(strands(a, b, n, s.rng), MID*1.04, 1.5, .5, .75, (.3,.4), .25)
        if sheen: s.strokes(strands(a, b, int(n*.8), s.rng, sheen, .45), LIGHT*.96, 1.6, .6, .72, (.5,.5), .25)
        s.strokes(strands(a, b, int(n*.7), s.rng), DARK*.5, 1.1, .4, .7, (.3,.4), .25)
    s.clip = keep
    if line: s.outline(outline_, DARK*.6, line*.8, passes, .6, alpha=.75)
def tress(s, root, c1, c2, tip, w, n=6, blunt=.22, edge=True, grow=.6):
    """A soft, curved strand of hair that swells and then narrows to its end."""
    P = [np.array(p, float) for p in (root, c1, c2, tip)]; t = np.linspace(0,1,44)[:, None]
    C = P[0]*(1-t)**3+3*P[1]*t*(1-t)**2+3*P[2]*t*t*(1-t)+P[3]*t**3; d = np.gradient(C, axis=0); N = np.stack([-d[:,1], d[:,0]], 1)/np.maximum(np.hypot(d[:,0], d[:,1]), 1e-6)[:, None]
    t = t[:, 0]; h = w*(.55+.45*np.sin(np.pi*np.clip(t*.8+.15,0,1)))*(1-(1-blunt)*np.clip((t-.45)/.55,0,1)**1.7)*np.clip((1-t)*14+.15,0,1)**.5
    q = np.concatenate([C+N*h[:, None], (C-N*h[:, None])[::-1]]); q = [tuple(p) for p in q]+[tuple(q[0])]
    m = s.shape(q); rows = np.arange(s.px.shape[0], dtype='float32')[:, None]/s.p.s
    y0, y1 = C[0,1], C[-1,1]; m = m*np.clip((rows-y0)/max(4,(y1-y0)*grow), 0, 1)       # It grows out of the hair behind it.
    keep = s.clip; full = m if keep is None else m*keep; s.lay(rgb(.38), full*(.82+.18*s.p.tooth)); s.clip = np.clip(cv2.GaussianBlur(full, (0,0), .8*s.p.s)*1.7, 0, 1)
    f = lambda o, a=0, b=44: (C+N*(h*o)[:, None])[a:b]
    s.strokes([f(o) for o in np.linspace(-.8,.8,n)], DARK*.6, 1.4, .4, .75, (.1,.35), .2); s.strokes([f(o, 4, 40) for o in np.linspace(-.6,.6,max(2,n//2))], MID*1.12, 1.3, .55, .7, (.3,.4), .2)
    s.clip = keep
    if edge: s.strokes([f(-1), f(1)], DARK*.5, 1.2, .4, .8, (.5,.2), .25)
def fly(s):
    """Loose hairs around the head."""
    r = s.rng
    for k in (-1, 1):
        s.strokes([[(200+k*r.uniform(0,30),36+r.normal(0,1.5)),(200+k*r.uniform(108,150),r.uniform(18,34),200+k*r.uniform(150,172),r.uniform(96,160))] for _ in range(5)], DARK, .95, .5, .7, taper=(.3,.6))
CAP = [(200,34),(92,28,38,92,46,196),(66,160,92,132,120,112),(200,86,280,112),(308,132,334,160,354,196),(362,92,308,28,200,34)]
def cap(s):
    lock(s, CAP, [([(200,37),(70,40,48,190)],[(200,37),(190,60,190,104)]),([(200,37),(210,60,210,104)],[(200,37),(330,40,352,190)])], 110, 0)
def wisp(s, root, mid, tip, w):
    (cx,cy),(mx,my),(tx,ty) = root, mid, tip
    tress(s, root, ((cx+mx*2)/3,(cy+my*2)/3), ((mx*2+tx)/3,(my*2+ty)/3), tip, w*.62, 4, .12)
def sweep(s, k, inner, n=110):
    """One side of a parting: hair that falls in a curve from the crown to the temple and past the ear."""
    outer = [(200,35),(312,26,364,92,357,214)]; q = [(200,35)]+outer[1:]+[(352,218)]+inner[::-1][:0]
    pts = points(inner, 3)[::-1]; q = outer+[(350,212)]+[tuple(p) for p in pts]+[(200,35)]
    lock(s, mirror(k, q), [(mirror(k, inner), mirror(k, outer))], n, 0)
    edge = points(mirror(k, inner), 2); s.strokes([edge, edge+np.array((0,1.4))], DARK*.5, 1.5, .45, .8, (.5,.2), .3)
    r = s.rng
    for i in range(4):                                          # A few strands leave the edge and curl back to it.
        a = edge[int(len(edge)*(.42+i*.09))]; b = edge[-1]+np.array((-k*(2+i*4), 6+i*6)); c = (a+b)/2+np.array((-k*(5+i*1.5), 8+i*2))
        s.strokes([[tuple(a),(*c,*b)]], DARK*.7, 1.4, .4, .8, (.3,.6), .3)
def fine(s, P, n, seed=3, gaps=(.35,.75), ragged=.05, tip=.42, hook=.07, loose=10, drop=0):
    """Bangs made of slender strands that lie side by side. P(e, t) gives the point at t (root 0, tip 1) of the strand that
    starts at e (-1 to 1). Each narrows to a fine, curved end, so slivers of skin open up between them."""
    r = np.random.default_rng(seed); m = 60; t = np.linspace(0, 1, m); d = 1/n
    es = np.clip(np.linspace(-1+d,1-d,n)+r.normal(0,.22*d,n), -1, 1); order = r.permutation(n)
    def ribbon(e, wide, start, end, bend):
        T = t*end; u = e+bend*np.clip(T-.55,0,1)**2*4
        C = np.array([P(a, b) for a, b in zip(u, T)]); G = np.gradient(C, axis=0); N = np.stack([-G[:,1], G[:,0]], 1)/np.maximum(np.hypot(G[:,0],G[:,1]),1e-6)[:, None]
        h = np.array([np.hypot(*(np.array(P(e+d,b))-np.array(P(e-d,b))))/2 for b in T])*wide; k = np.clip((t-start)/(1-start), 0, 1)
        return C, N, h*(1-(1-tip)*k**.8)*np.clip((1-t)*7+.10, 0, 1)**.7
    for i in order:
        if r.random() < drop: continue
        e = es[i]; C, N, h = ribbon(e, r.uniform(1.08,1.3), r.uniform(*gaps), 1-ragged*r.random(), np.sign(e)*hook*r.uniform(.4,1.4)+r.normal(0,.5*d))
        q = np.concatenate([C+N*h[:, None], (C-N*h[:, None])[::-1]]); mk = s.shape([tuple(p) for p in q]+[tuple(q[0])]); s.lay(rgb(.41+r.uniform(-.04,.03)), mk*(.88+.12*s.p.tooth))
        keep = s.clip; s.clip = np.clip(cv2.GaussianBlur(mk, (0,0), .7*s.p.s)*1.8, 0, 1); f = lambda o, a=0, b=m: (C+N*(h*o)[:, None])[a:b]
        s.strokes([f(-.92), f(.92)], DARK*.5, 1.25, .35, .85, (.3,.2), .15)
        s.strokes([f(o) for o in (-.4,.1,.5)], DARK*.62, 1.15, .4, .75, (.3,.3), .15); s.strokes([f(r.uniform(-.6,.6), r.integers(4,16), r.integers(38,56)) for _ in range(2)], MID*1.08, 1.2, .5, .8, (.4,.5), .15)
        s.strokes([f(r.uniform(-.7,.7), r.integers(10,16), r.integers(25,34)) for _ in range(2)], LIGHT, 1.4, .55, .8, (.5,.5), .15); s.clip = keep
    s.strokes([ribbon(e, 1, .5, r.uniform(.95,1.05), r.normal(0,1.6*d))[0][int(m*r.uniform(.2,.5)):] for e in r.uniform(-1,1,loose)], DARK*.5, 1.0, .3, .9, (.3,.6), .2)
def bez(a, b, c, d, t): return tuple(a[i]*(1-t)**3+3*b[i]*t*(1-t)**2+3*c[i]*t*t*(1-t)+d[i]*t**3 for i in (0,1))
def stray(s, k, n=5, y=150):
    """Long loose hairs that leave the side of the face."""
    r = s.rng
    s.strokes([[(200+k*r.uniform(40,60),96+r.uniform(-8,8)),(200+k*r.uniform(84,100),y+r.uniform(-8,10),200+k*r.uniform(140,160),y+r.uniform(22,50))] for _ in range(n)], DARK*.5, 1.0, .35, .85, (.4,.5), .3)
def point(s, x, y, w=13):
    """Closes the top of a parting to a soft point."""
    q = [(x-w,y-34),(x+w,y-34),(x+w*.7,y-12,x,y),(x-w*.7,y-12,x-w,y-34)]; m = s.wobble(s.shape(q), 1); s.lay(rgb(.43), m); keep = s.clip; s.clip = m
    s.strokes([[(x+o*w,y-36),(x+o*w*.3,y-14,x+o*2,y)] for o in np.linspace(-.9,.9,5)], DARK*.7, 1.2, .5, .6, (0,.4), .2); s.clip = keep
def sides_(s, inner):
    for k in (-1, 1): sweep(s, k, inner); stray(s, k, 4)
OPEN_ = [(200,36),(212,44,220,74),(252,144,348,182)]
def beside(s, x, w, n=3, **a):
    """The few strands between the bangs and the side of the hair."""
    for k in (-1, 1): fine(s, lambda e,t,k=k: bez((200+k*(18+4*e),40),(200+k*(24+6*e),88),(200+k*(x-26+8*e),138),(200+k*(x+w*e),174-3*e),t), n, 20+k, (.3,.5), .1, loose=2, **a)
TRY = {
 'a': lambda s: (sides_(s, OPEN_), fine(s, lambda e,t: bez((200+e*9,36),(200+e*27,78),(200+e*31,132),(200+e*57,179-8*e*e),t), 24)),
 'b': lambda s: (sides_(s, OPEN_), fine(s, lambda e,t: bez((200+e*9,36),(200+e*26,78),(200+e*46,130),(200+e*74,181-14*e*e),t), 22, 5, (.32,.55), .12, .26, .08, 14, .1)),
 'c': lambda s: [sweep(s, k, [(200,36),(206,60,214,84),(244,146,348,182)]) for k in (-1,1)]+[point(s, 200, 77, 4)]+[fine(s, lambda e,t,k=k: bez((200+k*(6+5*e),38),(200+k*(16+12*e),92),(200+k*(40+22*e),158-12*e),(200+k*(112+14*e),172-9*e),t), 10, 4+k, (.5,.8), .10, .3, .02, 4) for k in (-1,1)],
 'd': lambda s: (cap(s), fine(s, lambda e,t: bez((200+e*16,35),(200+e*98,48),(200+e*126,120),(200+e*122,176+5*e*e),t), 66, 4, (.72,.95), .04, .6, .05, 16)),
 'e': lambda s: (sweep(s, 1, [(200,36),(228,40,234,66),(262,140,348,182)]), sweep(s, -1, [(200,36),(204,44,210,70),(258,144,350,182)]), point(s, 197, 84, 9), fine(s, lambda e,t: bez((212+e*14,36),(222+e*24,84),(206+e*38,138),(176+e*72,182-10*e*e+6*e),t), 26, 6, (.4,.75), .06, .4, -.05), stray(s, 1)),
 'g': lambda s: (sides_(s, [(200,36),(224,42,232,72),(262,138,348,178)]), fine(s, lambda e,t: bez((200+e*10,36),(200+e*42,70),(200+e*56,120),(200+e*102,150+36*e*e),t), 44, 8, (.55,.88), .05, .55, .06)),
 'h': lambda s: (sides_(s, [(200,36),(224,42,232,74),(264,144,348,182)]), fine(s, lambda e,t: bez((200+e*10,36),(200+e*66,62),(200+e*106,140),(200+e*80,183-8*e*e),t), 46, 9, (.66,.92), .04, .6, -.08, 14)),
}
@many('try', list('abcdegh'))
def try_(s, kind): TRY[kind](s); fly(s)
@many('fringe', ['wispy','swept','parted','full','back','curly','crop'])
def fringe(s, kind):
    r = np.random.default_rng(12); fan = lambda x, x0, y0, y1, w, curl=0, **a: tress(s, (x0,y0), (x0+(x-x0)*.16,y0+(y1-y0)*.42), (x-curl*.4+(x-x0)*.02,y1-(y1-y0)*.34), (x+curl,y1), w, **a)
    if kind == 'wispy':
        # See-through bangs: slender strands that fan out from the crown and curl at their ends, between two soft sweeps.
        crown_ = [(200,35),(174,36,164,58,168,86),(200,94,232,86),(236,58,226,36,200,35)]
        lock(s, crown_, [([(200,36),(170,44,170,92)],[(200,36),(230,44,230,92)])], 60, 0, sheen=(.3,.7))
        ends = np.linspace(-1,1,11)
        for i in (0,10,2,8,4,6,1,9,3,7,5):
            e = ends[i]+r.normal(0,.025); a = 1 if e > 0 else -1; x = 200+e*70; y = 178-abs(e)**2*17+r.uniform(-4,3); x0 = 200+e*27
            b = e if i % 3 else e*.4-.5*a*(abs(e) < .5); tress(s, (x0,58), (x0+e*2,104), (x0+(x-x0)*.52,y-42), (x+b*13,y), 6.0-abs(e)*1.0, 8, .72, False, .3)
        for e in r.uniform(-1,1,34):
            x = 200+e*72; x0 = 200+e*28; y = 176-abs(e)**2*16+r.uniform(-9,8); s.strokes([[(x0,64),(x0+e*2,106,x0+(x-x0)*.5,y-42,x+e*13,y+3)]], DARK*.55, 1.15, .3, .85, (.2,.4), .3)
        for k in (-1, 1): sweep(s, k, [(200,36),(224,48,227,74),(256,146,348,186)])
        fly(s)
    elif kind == 'swept':
        # One smooth fall of hair from a side parting.
        R = [(238,40),(320,20,362,96,356,214),(350,206),(338,166,300,150),(262,128,246,66),(238,40)]
        lock(s, R, [([(240,40),(252,120,350,190)],[(240,38),(362,34,356,212)])], 100, 0)
        L = [(246,36),(96,8,34,96,44,214),(50,206),(54,176,70,166),(150,158,206,116),(238,92,250,52),(246,36)]
        lock(s, L, [([(248,40),(56,6,45,208)],[(250,44),(232,140,56,176)])], 210, 0, sheen=(.18,.46))
        edge = points([(250,48),(238,92,206,116),(150,158,70,167),(56,172,48,200)], 2)
        s.strokes([edge, edge+np.array((.4,1.6)), edge+np.array((0,-2))], DARK*.5, 1.6, .5, .8, (.4,.2), .4)
        for i, t in enumerate((.42,.52,.62,.72)):
            a = edge[int(len(edge)*t)]; s.strokes([[tuple(a),(a[0]-34,a[1]+14+i,a[0]-62-i*4,a[1]+18+i*5)]], DARK*.7, 1.4, .4, .8, (.3,.6), .3)
        edge = points([(246,60),(262,128,300,150),(338,166,352,204)], 2); s.strokes([edge, edge+np.array((0,1.4))], DARK*.5, 1.5, .5, .8, (.4,.2), .4); point(s, 243, 79, 7); fly(s)
    elif kind == 'parted':
        for k in (-1, 1): sweep(s, k, [(199,36),(204,76,232,118),(272,158,348,186)], 140)
        fly(s)
    elif kind == 'full':
        # Rounded bangs in soft locks that turn under.
        q = [(200,34),(92,28,38,92,46,212),(54,190,76,177),(136,166,200,166),(264,166,324,177),(346,190,354,212),(362,92,308,28,200,34)]
        lock(s, q, [([(200,36),(64,38,50,206)],[(200,36),(194,90,196,166)]),([(200,36),(206,90,204,166)],[(200,36),(336,38,350,206)])], 150, 0)
        low = lambda e: 168+abs(e)**2.2*14
        for e in np.concatenate([np.linspace(-1,1,60)+r.normal(0,.012,60)]):
            x = 200+e*130; L = r.uniform(3,9); s.strokes([[(x-e*3,low(e)-34),(x+e*3,low(e)-10,x-e*5,low(e)+L)]], DARK*(.6 if r.random() < .7 else 1.6), 2.2, .35, .85, (.4,.45), .3)
        for e in (-.62,-.2,.31,.74):                              # Small partings where the forehead shows.
            x = 200+e*130; n = 5*(1-abs(e)*.3); m = s.shape([(x-n,low(e)+12),(x+e*2,low(e)-6,x+e*6,low(e)-26),(x+n*.6,low(e)-6,x+n,low(e)+12),(x-n,low(e)+12)]); s.px *= (1-m*.95)[..., None]
        fly(s)
    elif kind == 'back':
        q = [(200,32),(100,26,42,90,48,206),(56,150,96,116),(144,84,200,84),(256,84,304,116),(344,150,352,206),(358,90,300,26,200,32)]
        lock(s, q, [([(96,118),(56,150,50,204)],[(200,86),(170,40,120,44)]),([(200,86),(230,40,280,44)],[(304,118),(344,150,350,204)])], 70, 0, sheen=None)
        s.clip = crayon(s, s.shape(q)); fans = [[(x,87+abs(x-200)**2*.0024),(x+(x-200)*.02,62,200+(x-200)*1.12,40+abs(x-200)*.12)] for x in r.uniform(100,300,130)]
        s.strokes(fans[:60], DARK*.6, 1.6, .45, .75); s.strokes(fans[60:100], MID*1.05, 1.5, .5, .75); s.strokes(fans[100:], LIGHT*.95, 1.5, .6, .7); s.clip = None
        for k in (-1, 1): tress(s, (200+k*118,136), (200+k*142,160), (200+k*146,196), (200+k*128,234), 3, 4, .1)
    elif kind == 'curly': curls(s, [(200+np.cos(t)*124,166-np.sin(t)*92) for t in np.linspace(.12,np.pi-.12,12)]+[(200+x,104+abs(x)*.12) for x in (-66,-33,0,33,66)], 25, 2)
    else:
        # Short and tousled: locks that all lean one way.
        lock(s, [(222,34),(104,16,38,88,50,208),(62,186,78,150),(140,112,206,110),(280,112,322,150),(338,186,350,208),(364,84,306,20,222,34)], [([(226,36),(56,20,54,204)],[(226,36),(190,70,190,112)]),([(226,36),(234,70,236,112)],[(226,36),(352,30,348,204)])], 130, 0)
        for i in list(range(0,12,2))+list(range(1,12,2)):
            t = i/11; x0 = 132+t*160; x = 86+t*214; y = 160-np.sin(t*np.pi)*10+r.uniform(-4,5); tress(s, (x0,72), (x0+10,104), (x+22,y-18), (x-12,y), 12, 10, .4, False)
        for k, x in ((-1,74),(1,326)): tress(s, (x,136), (x+k*8,154), (x+k*14,176), (x+k*8,204), 8, 7, .15, False)
        s.strokes([[(224,38),(206,14,182,14)],[(228,38),(234,14,256,18)],[(220,38),(192,22,166,26)]], DARK*.6, 2.2, .35, .85, taper=(0,.8)); fly(s)
@many('sides', ['long','thin'])
def sides(s, kind):
    r = np.random.default_rng(3)
    for k in (-1, 1):
        X = lambda x, y: (200+k*(x-200), y)
        if kind == 'long':
            q = mirror(k, [(296,70),(350,96,357,190),(364,250,340,306),(326,286,330,220),(326,150,284,104),(296,70)])
            lock(s, q, [(mirror(k,[(292,66),(368,120,344,304)]), mirror(k,[(284,96),(326,140,332,296)]))], 60, 0)
            for n in range(4): tress(s, X(333+n*5,176), X(342+n*4,214), X(344+n*3,258), X(322+n*8,292+r.uniform(-8,22)), 5, 5, .1)
        else:
            for n in range(3): tress(s, X(337+n*5,164), X(348+n*3,190), X(350+n*2,220), X(330+n*7,250+r.uniform(-12,16)), 3.2, 4, .1)
def bun(s, x, y, rad=46):
    e = ellipse(x, y, rad*2, rad*1.9)
    lock(s, e, [([(x-rad,y+10),(x-10,y-rad*1.3,x+rad,y)],[(x-rad*.6,y+rad*.8),(x+8,y+10,x+rad*.9,y+rad*.5)])], 46, 2)
    s.strokes([[(x-rad*.5,y+6),(x-6,y-24,x+rad*.45,y-4),(x+rad*.3,y+22,x-6,y+16)]], DARK, 1.8, .5, .8)
def curls(s, where, rad=25, seed=3):
    r = np.random.default_rng(seed)
    for x, y in where: R = rad*r.uniform(.8,1.15); s.lay(rgb(.24), crayon(s, s.shape(ellipse(x,y,R*2.05,R*2))))
    for x, y in where:
        R = rad*r.uniform(.75,1.0); a0 = r.uniform(0,6.3); sg = r.choice([-1,1])
        def spiral(k0, k1, turns):
            t = np.linspace(0,1,46); a = a0+sg*t*turns*6.28; q = R*lerp(k0,k1,t); return np.stack([x+np.cos(a)*q, y+np.sin(a)*q], 1)
        s.strokes([spiral(1.02,.2,1.7)], DARK*.4, 3.4, .5, .85); s.strokes([spiral(.9,.2,1.6)], MID*1.2, 3.0, .6, .85); s.strokes([spiral(.68,.3,1.2)], LIGHT, 2.6, .6, .85)

BACK = [(52,220),(36,40,200,36),(364,40,348,220),(200,262,52,220)]
def crown(s): lock(s, BACK, [([(200,38),(34,30,52,224)],[(200,40),(196,120,190,240)]),([(200,40),(204,120,210,240)],[(200,38),(366,30,348,224)])], 80, 0)
def curtain(s, right, inner, down, hem=None):
    """Long hair, drawn as a right half and its mirror image."""
    for k in (-1, 1):
        q = [(200,38)]+right+[(200,right[-1][-1]-8),(200,38)]; lock(s, mirror(k, q), [(mirror(k, [(200,40)]+right[:down]), mirror(k, inner))], 130, 0)
        if hem: x0, x1, y, L, curl = hem
        for t in np.linspace(0,1,11) if hem else ():
            x = 200+k*(x0+(x1-x0)*t+s.rng.uniform(-3,3)); tress(s, (x,y-34), (x+k*2,y-12), (x+k*4,y+L*.4), (x-k*curl*(.4+t),y+L*(.6+.4*np.sin(t*3))+s.rng.uniform(-4,5)), 9, 8, .12, False)
    left = [tuple(400-v if i % 2 == 0 else v for i, v in enumerate(q)) for q in right]; n = len(right) if not hem else 2
    for q in (right, left): s.strokes([[(200,38)]+q[:n]], DARK*.6, 1.9, .55, .8, (0,.1))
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
    if style == 'bob': curtain(s, [(318,36,372,120,366,226),(364,292,350,322,318,334),(280,346,240,344)], [(200,40),(214,150,216,344)], 2, (20,146,322,26,16))
    elif style == 'long': curtain(s, [(322,34,370,110,366,230),(364,330,374,430),(330,452,286,440)], [(200,40),(236,180,262,440)], 2, (76,162,424,34,12))
    elif style == 'waves': curtain(s, [(270,34,330,70),(384,150,362,214),(346,256,376,296),(392,346,350,366),(366,392,330,404),(286,410,264,380)], [(200,40),(236,200,250,390)], 4, (64,146,384,26,10))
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
        curtain(s, [(322,34,370,110,364,230),(362,310,372,390),(330,412,280,402)], [(200,40),(236,180,258,402)], 2, (70,160,388,34,12)); bun(s, 200, 30, 30)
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
            s.outline(ellipse(cx, cy, 116, 100), 0x5C4030, 4.2, 2, .25); s.strokes([[(cx-40,cy-16),(cx-32,cy-36,cx-12,cy-41)]], 0xFFFFFF, 2.4, .5, .7)
            s.strokes([[(200+k*131,cy-8),(200+k*142,cy-12)]], 0x5C4030, 4, .25)
        s.strokes([[(184,202),(200,192,216,202)]], 0x5C4030, 4, .25)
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

GREY = ('hair','fringe','try','sides','over','shaved','iris','head','neck','top','arms','hands','legs','tie')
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
