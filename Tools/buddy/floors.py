#!/usr/bin/env python3
"""Paints the floors for My Room into Artwork/Scenes, 2000 wide and 533 tall. Run it with names to redraw only those."""
import sys
from multiprocessing import Pool
from canvas import *
FLOORS = {}
def floor(name):
    def keep(f): FLOORS[name] = f; return f
    return keep
def at(x, d):
    """A spot on the floor. x counts from the middle at the front edge, d away from it. The boards in the room run to the same point."""
    z = 1+d*.0004; return 1000+x/z, 913/z-380
def tile(*corners): return poly(*[at(*p) for p in corners])
def ground(c, color, dye): c.wash(box(-20,-20,2040,580), color, dye, wet=.28, grain=.14, edge=0, wob=0)
def shine_on(c, color): c.glow(1000, 560, 2100, 480, color, .3, dye=.72); c.pen([[(0,3),(2000,3)]], color, 5, .4, .9, (0,0), step=14, dye=.12)
def joins(c, lines, color, dye=.2, width=2.2): c.pen([[at(*a),at(*b)] for a, b in lines], color, width, .5, .75, (0,0), .5, step=14, dye=dye)
def shown(q): return max(p[0] for p in q) > -10 and min(p[0] for p in q) < 2010 and max(p[1] for p in q) > -10 and min(p[1] for p in q) < 545

@floor('boards')
def _(c):
    A = 0xE0BC90; ground(c, A, .5); r = c.rng; lines = []
    for i in range(-15, 15):
        lines.append(((i*170,-60),(i*170,3600))); d = r.uniform(-200,600)
        while d < 3600:
            c.wash(tile((i*170,d),(i*170+170,d),(i*170+170,d+760),(i*170,d+760)), A, float(r.uniform(.42,.6)), wet=.3, edge=.06, alpha=.8); lines.append(((i*170,d),(i*170+170,d))); d += 760
    joins(c, lines, A); c.hatch(box(0,0,2000,533), A, 12, 1.5, 1.2, .25, dye=.32); shine_on(c, A)
@floor('herringbone')
def _(c):
    A = 0xC99A68; ground(c, A, .5); w, h = 210, 84; lines = []
    for i in range(-13, 13):
        up = i % 2 == 0; lines.append(((i*w,-60),(i*w,3600)))
        for j in range(-4, 46):
            d = j*h; a, b = (d, d+w*.9) if up else (d+w*.9, d); q = tile((i*w,a),(i*w+w,b),(i*w+w,b+h),(i*w,a+h))
            if shown(q): c.wash(q, A, float(c.rng.uniform(.36,.64)), wet=.3, edge=.08, alpha=.85); lines.append(((i*w,a),(i*w+w,b)))
    joins(c, lines, A, .2, 1.8); shine_on(c, A)
@floor('tatami')
def _(c):
    A = 0xCDC78A; ground(c, A, .56)
    for j in range(-1, 6):
        for i in range(-4, 4):
            x, d = i*760+(j % 2)*380, j*620; q = tile((x,d),(x+760,d),(x+760,d+620),(x,d+620))
            if not shown(q): continue
            c.wash(q, A, .52+.05*((i+j) % 2), wet=.35, edge=.1); c.hatch(q, A, 6 if j < 2 else 4, 0, 1.2, .5, dye=.34)
            for a in (d, d+560): e = tile((x,a),(x+760,a),(x+760,a+60),(x,a+60)); c.wash(e, A, .3, wet=.3); c.outline(e, A, 1.4, 1, dye=.16)
            c.outline(q, A, 2, 1, dye=.12)
    shine_on(c, A)
@floor('checks')
def _(c):
    A = 0xE7A9AE; ground(c, A, .9); s = 250; lines = []
    for i in range(-11, 11):
        lines.append(((i*s,-60),(i*s,3600)))
        for j in range(-1, 15):
            q = tile((i*s,j*s),(i*s+s,j*s),(i*s+s,j*s+s),(i*s,j*s+s))
            if shown(q): c.wash(q, A, .52 if (i+j) % 2 else .93, wet=.35, edge=.14)
    lines += [((-2750,j*s),(2750,j*s)) for j in range(0,15)]; joins(c, lines, A, .26, 2); shine_on(c, A)
@floor('flowers')
def _(c):
    A = 0x8FB0C6; ground(c, A, .9); s = 300; lines = []
    for i in range(-10, 10):
        lines.append(((i*s,-60),(i*s,3600)))
        for j in range(-1, 13):
            x, d = i*s+s/2, j*s+s/2; P = lambda a, r: at(x+np.cos(a)*r, d+np.sin(a)*r)
            if not shown(tile((i*s,j*s),(i*s+s,j*s),(i*s+s,j*s+s),(i*s,j*s+s))): continue
            R = lambda x0, d0, r: [at(x0+np.cos(t)*r, d0+np.sin(t)*r) for t in np.linspace(0,6.2832,13)]
            for a in np.arange(6)*np.pi/3: c.wash(R(x+np.cos(a)*62, d+np.sin(a)*62, 34), A, .5, edge=.12, wob=.6)
            c.wash(R(x, d, 27), A, .8, edge=.1, wob=.4); c.outline(R(x, d, 27), A, 1.4, 1, dye=.3); c.wash(tile((i*s,j*s-46),(i*s+46,j*s),(i*s,j*s+46),(i*s-46,j*s)), A, .4, edge=.1, wob=.5)
    lines += [((-3000,j*s),(3000,j*s)) for j in range(0,13)]; joins(c, lines, A, .4, 1.8); shine_on(c, A)
@floor('carpet')
def _(c):
    A = 0xE3B4B8; ground(c, A, .6); r = c.rng
    for _ in range(2600):
        d = 3500*r.uniform(0,1)**1.6; x = r.uniform(-1000,1000)*(1+d*.0004); u, v = at(x, d); k = 1/(1+d*.0004); c.pen([[(u,v),(u+5*k,v+6*k,u+12*k,v-1)]], A, 2.4*k, .5, .5, dye=float(r.choice([.44,.5,.84])))
    for j in range(13):
        for i in range(-9, 9):
            x, d = i*330+(j % 2)*165, 120+j*270; u, v = at(x, d); k = 1/(1+d*.0004)
            if -30 < u < 2030: c.wash([(u,v+13*k),(u-34*k,v-3*k,u-20*k,v-13*k),(u-8*k,v-19*k,u,v-7*k),(u+8*k,v-19*k,u+20*k,v-13*k),(u+34*k,v-3*k,u,v+13*k)], A, .93, edge=.1, wob=1.5)
    shine_on(c, A)
@floor('meadow')
def _(c):
    A = 0xA8C684; ground(c, A, .52); r = c.rng
    for _ in range(24): u, v = r.uniform(0,2000), r.uniform(20,520); c.glow(u, v, 420, 110, A, .5, dye=float(r.choice([.4,.66])))
    spots = sorted((3500*r.uniform(0,1)**1.5 for _ in range(1500)), reverse=True)
    for n, d in enumerate(spots):
        k = 1/(1+d*.0004); u, v = at(r.uniform(-1000,1000)/k, d); c.pen([[(u-7*k,v),(u-8*k,v-9*k,u-12*k,v-15*k)],[(u,v),(u,v-14*k,u+2*k,v-21*k)],[(u+7*k,v),(u+9*k,v-8*k,u+14*k,v-13*k)]], A, 2.4*k, .4, .7, dye=float(r.choice([.26,.34,.7])))
        if n % 16 == 0:
            for a in range(6): c.wash(ellipse(u+np.cos(a*1.047)*11*k, v-20*k+np.sin(a*1.047)*8*k, 14*k, 10*k, a*1.047), 0xFFFDF4, edge=.04, grain=.04, wob=.2)
            c.wash(ellipse(u, v-20*k, 10*k, 8*k), 0xF1C35B, wob=.1)
    c.pen([[(0,3),(2000,3)]], A, 5, .4, .9, (0,0), step=14, dye=.12)

def draw(name):
    c = Canvas(2000, 533, 1, back=0xFBF3E4); FLOORS[name](c); c.save('Scenes/floor-'+name, solid=True); p = ART/'Scenes'/f'floor-{name}.png'
    Image.open(p).save(p.with_suffix('.jpg'), quality=88, subsampling=0); p.unlink()
    # Fewer greys take less space and look the same.
    p = ART/'Scenes'/f'floor-{name}-tint.png'; Image.open(p).convert('L').point(lambda g: min(255, (g+2)//4*4)).save(p, optimize=True); return name
if __name__ == '__main__':
    want = [n for n in FLOORS if not sys.argv[1:] or n in sys.argv[1:]]
    with Pool() as pool: print(*pool.map(draw, want, 1))
