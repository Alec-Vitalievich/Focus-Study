#!/usr/bin/env python3
"""Draws furniture, desk things and treats into Artwork/Things. Run it with names to redraw only those."""
import sys
from multiprocessing import Pool
from canvas import *
THINGS = {}
def thing(name, w, h, s=2):
    def keep(f): THINGS[name] = (f, w, h, s); return f
    return keep
WOOD, OAK, DARKWOOD, CREAM, STRAW = 0xC08A58, 0xDCB07C, 0x8A5A3E, 0xF8EDD8, 0xD9C98C
GREENS = [0x8DB070, 0x7A9E63, 0xA7C486, 0x688C58]

def shade(c, p, color=0x6B4636, a=.22, dye=None): c.hatch(p, color, 7, .9, 1.2, a, dye=dye)
def shine(c, *lines): c.pen(list(lines), 0xFFFAEE, 4, .55, .75)
def tabletop(c, w, y, d, inset, color, dye=None, thick=16, grain=True):
    """A board seen from a little above. y is its back edge, d how deep it looks."""
    q = poly((inset,y),(w-inset,y),(w-6,y+d),(6,y+d)); front = box(6, y+d-2, w-12, thick, 4)
    c.draw(front, color, dye=.40 if dye else None); c.draw(q, color, dye=dye)
    if grain: c.hatch(q, SOFT, 9, 0, 1.2, .35, dye=.28 if dye else None)
    c.pen([[(inset+20,y+d*.3),(w*.45,y+d*.26)]], 0xFFF6E2, 3, .7, .5); return q
def leg(c, x, y, w, h, color, dye=None): c.draw(box(x, y, w, h, 3), color, dye=dye); c.pen([[(x+w*.7,y+6),(x+w*.7,y+h-6)]], SOFT, 1.4, dye=.25 if dye else None, alpha=.5)
def books(c, x, y, w, h, colors, lean=False):
    """A row of book spines standing on y."""
    end = x+w; i = 0
    while x < end-8:
        bw = min(end-x, c.rng.uniform(12,24)); bh = h*c.rng.uniform(.68,.98); col = colors[i % len(colors)]; i += 1
        q = box(x, y-bh, bw, bh, 2); c.draw(q, col, width=1.3); c.pen([[(x+3,y-bh*.8),(x+bw-3,y-bh*.8)],[(x+3,y-bh*.72),(x+bw-3,y-bh*.72)]], 0xFFF3DA, 1.5, alpha=.8); x += bw+.5
SPINES = [0xD98A94, 0x93AD86, 0x8AA9C6, 0xE6C27C, 0xA894BE, 0xE9DCC4, 0xC2705F]
def pot(c, x, y, w, h, color=0xC98463, dye=None):
    q = poly((x-w*.42,y-h),(x+w*.42,y-h),(x+w*.32,y),(x-w*.32,y)); c.draw(q, color, dye=dye); shade(c, poly((x,y-h),(x+w*.42,y-h),(x+w*.32,y),(x+w*.05,y)), dye=.3 if dye else None)
    c.draw(box(x-w*.48, y-h-h*.16, w*.96, h*.24, 5), color, dye=dye)
def face(c, x, y, k=1):
    """Two dots, a smile and warm cheeks."""
    for d in (-1, 1): c.wash(ellipse(x+d*15*k, y, 6*k, 7*k), 0x3A2420, wob=0); c.glow(x+d*26*k, y+8*k, 20*k, 12*k, 0xEE7F88, .8)
    c.pen([[(x-5*k,y+5*k),(x,y+11*k,x+5*k,y+5*k)]], 0x3A2420, 2*k)

# ---------- tables

@thing('table-tea', 840, 300)
def _(c):
    for x in (54, 734): leg(c, x, 170, 52, 126, DARKWOOD)
    c.draw(box(70, 168, 700, 34, 4), 0x7B4E36); tabletop(c, 840, 8, 136, 66, 0xA06A45, thick=26)
@thing('table-cafe', 760, 280)
def _(c):
    c.draw([(340,150),(352,230,330,262),(300,272),(460,272),(430,262),(408,230,420,150),(340,150)], 0x4C4A4C); c.pen([[(330,262),(250,262,214,276)],[(430,262),(510,262,546,276)]], 0x3A3436, 9, .3)
    c.draw(ellipse(380, 96, 752, 176), 0xD9C6B4); c.draw(ellipse(380, 86, 748, 164), 0xF6EFE6); r = c.rng
    with c.clip(ellipse(380, 86, 740, 156)):
        for _ in range(16): x, y = r.uniform(20,720), r.uniform(10,150); c.pen([[(x,y),(x+r.uniform(30,90),y+r.uniform(-20,20),x+r.uniform(100,190),y+r.uniform(-12,30))]], 0xB7A8A6, 2, .7, .5)
@thing('table-library', 1440, 306, 1.6)
def _(c):
    for x in (70, 1290): leg(c, x, 180, 80, 122, DARKWOOD)
    c.draw(box(100, 176, 1240, 46, 4), 0x80513A); c.hatch(box(100,176,1240,46), INK, 8, 0, 1.2, .3); tabletop(c, 1440, 8, 144, 74, 0xB27A4E, thick=28)
@thing('table-hall', 920, 226)
def _(c):
    q = box(34, 100, 852, 122, 4); c.draw(q, 0xC99A66)
    for x in (247, 460, 673): c.pen([[(x,104),(x,218)]], SOFT, 1.8)
    c.hatch(q, SOFT, 10, 1.57, 1.2, .3); tabletop(c, 920, 8, 90, 40, 0xE0B984, thick=20)
@thing('lowTable', 640, 236)
def _(c):
    for x in (44, 552): leg(c, x, 140, 44, 92, OAK, .45)
    c.draw(box(60, 138, 520, 28, 4), OAK, dye=.42); tabletop(c, 640, 6, 112, 48, OAK, .5, 22)
@thing('kotatsu', 640, 340)
def _(c):
    q = [(60,60),(580,60),(622,220,634,322),(560,340,500,326),(420,342,330,328),(240,342,150,326),(80,340,6,322),(18,220,60,60)]
    c.draw(q, 0xC9626B, dye=.5)
    with c.clip(q):
        for x0, x1 in ((120,70),(215,190),(320,320),(425,450),(520,570)): c.pen([[(x0,150),(x1,336)]], 0xC9626B, 2.4, dye=.22)
        for y in (214, 268): c.pen([[(10,y+6),(320,y+22,630,y+6)]], 0xC9626B, 2.2, dye=.22)
        for i, x in enumerate((88,196,320,444,552)):
            for j, y in enumerate((186,246,302)): c.flower(x+(j-1)*(x-320)*.05, y, 17, 0xFBEBD2, 0xE9B64C, turn=i+j)
    c.pen([[(30,316),(150,318,330,320),(520,320,612,314)]], 0xFBEBD2, 6, .4); tabletop(c, 640, 6, 118, 54, 0xB98253, thick=20)
@thing('makeupTable', 640, 560)
def _(c):
    P = 0xF0C9C0
    for x in (40, 566): c.draw([(x,440),(x+34,440),(x+26,556),(x+10,556),(x,440)], P, dye=.5)
    q = box(30, 378, 580, 86, 6); c.draw(q, P, dye=.5)
    for x in (48, 326): c.draw(box(x, 392, 266, 58, 6), P, dye=.62); c.draw(ellipse(x+133, 421, 20, 18), 0xE2B65A, width=1.6)
    tabletop(c, 640, 278, 100, 40, P, .56, 14, False)
    c.pen([[(120,300),(120,230)]], 0xC79A45, 12, .3); c.draw(ellipse(120, 304, 96, 22), 0xDDB25C); c.draw(ellipse(120, 146, 214, 270), P, dye=.5); c.draw(ellipse(120, 146, 172, 226), 0xDCEAEA)
    with c.clip(ellipse(120,146,168,222)): c.glow(150, 190, 160, 150, 0xF7D9C8, .5); c.pen([[(70,150),(110,70)],[(88,176),(140,84)]], 0xFFFFFF, 9, .6, .8)
    c.flower(196, 44, 24, 0xF4B7C2); c.flower(222, 72, 16, 0xFBE3E6)
    c.draw(box(250, 298, 30, 48, 5), 0xE58AA0); c.draw(box(255, 282, 20, 18, 3), 0xF3D9A2); c.draw(ellipse(576, 340, 64, 26), 0xF4B7C2); c.draw(ellipse(576, 330, 64, 26), 0xFBE3E6); c.pen([[(520,340),(552,300)]], 0xA06A45, 5); c.draw(ellipse(556, 294, 26, 32, .6), 0xF1BFC7)
@thing('tatamiBed', 800, 330)
def _(c):
    top = poly((96,96),(704,96),(784,246),(16,246)); c.draw(box(16, 244, 768, 44, 4), OAK, width=2.2); c.hatch(box(16,244,768,44), SOFT, 8, 0, 1.2, .35)
    for x in (30, 720): leg(c, x, 286, 50, 38, WOOD)
    c.draw(top, STRAW); c.hatch(top, 0x8F8450, 6, 0, 1.1, .45); c.pen([[(104,100),(28,242)],[(696,100),(772,242)],[(400,98),(400,244)]], 0x5F7A52, 9, .3)
    q = [(170,74),(640,74),(690,90,700,120),(742,206),(748,240,700,240),(96,240),(56,238,64,206),(112,110),(128,76,170,74)]; c.draw(q, 0xFFFAF0)
    d = [(330,66),(650,68),(704,84,716,120),(756,214),(764,252,704,250),(320,250),(286,250,290,214),(300,110),(306,70,330,66)]; c.draw(d, 0x9DB8D2, dye=.5)
    with c.clip(d):
        for i in range(5): c.pen([[(292,96+i*36),(520,88+i*38,760,100+i*36)]], 0x9DB8D2, 1.8, dye=.26, alpha=.7)
        for i, (x, y) in enumerate([(400,108),(520,140),(640,106),(420,200),(560,216),(690,190)]): c.flower(x, y, 17, 0xFFF6E6, 0xE9B64C, turn=i)
    c.draw([(322,64),(352,62,352,110),(346,190,340,250),(300,256,282,246),(280,140,322,64)], 0xFFFAF0)
    c.draw([(150,70),(250,62),(282,70,276,104),(262,150),(254,168,220,166),(120,164),(92,160,102,132),(116,92),(124,72,150,70)], 0xFFFDF6); c.pen([[(130,130),(180,146,244,138)],[(150,92),(200,100,250,92)]], 0xBFAE9A, 2, .6, .6)

# ---------- furniture

@thing('seat', 520, 480)
def _(c):
    A = 0x9CC5AB
    for x in (84, 402): leg(c, x, 430, 34, 46, WOOD)
    c.draw([(90,240),(70,40,150,20),(260,-6,370,20),(450,40,430,240),(260,280,90,240)], A, dye=.5)
    for x, y in ((180,96),(260,84),(340,96),(220,150),(300,150)): c.wash(ellipse(x,y,12,10), A, dye=.24); c.pen([[(x-20,y-12),(x,y-2,x+20,y-12)]], A, 1.6, dye=.26, alpha=.6)
    c.draw(box(96, 250, 328, 96, 30), A, dye=.58); c.draw(box(84, 334, 352, 104, 16), A, dye=.46); c.pen([[(110,344),(260,356,410,344)]], A, 2, dye=.2)
    for k in (-1, 1): x = 260+k*200; c.draw([(x-44,250),(x-56,196,x,194),(x+56,196,x+44,250),(x+42,430),(x+30,444,x-30,444),(x-42,430),(x-44,250)], A, dye=.52); c.pen([[(x-24,250),(x-28,222,x,220),(x+28,222,x+20,262)]], A, 2, dye=.24)
    c.hatch(box(100,336,320,100), 0, 10, .8, 1.2, .3, dye=.3)
@thing('bookcase', 460, 660)
def _(c):
    W = 0xD2A06C; c.draw([(16,60),(230,-24,444,60),(444,652),(16,652),(16,60)], W, dye=.5); c.draw(box(40, 78, 380, 548, 4), W, dye=.3); c.hatch(box(40,78,380,548), W, 8, .9, 1.2, .4, dye=.2)
    c.flower(230, 44, 20, 0xF4B7C2); c.leaf(252, 46, 34, .2); c.leaf(208, 46, 34, 2.94)
    for i, y in enumerate((230, 380, 530, 640)):
        if i < 3: books(c, 50 if i != 1 else 180, y-2, (230 if i == 0 else 230 if i == 1 else 260), 120, SPINES[i:]+SPINES[:i])
        c.draw(box(28, y-4, 404, 18, 3), W, dye=.56)
    pot(c, 350, 226, 84, 54); c.foliage(350, 142, 96, 70, GREENS, 20, 15)
    c.draw(ellipse(108, 346, 86, 66), 0xE9DCC4); c.draw(box(94, 298, 28, 20, 4), 0xE9DCC4); c.pen([[(70,346),(108,356,146,346)]], 0x7DA0BE, 5)
    c.draw(box(330, 446, 76, 78, 4), 0xF4D9A6); c.wash(ellipse(368,482,34,30), 0xE58AA0)
    c.draw(box(56, 570, 160, 54, 6), 0xC9A878); c.hatch(box(56,570,160,54), SOFT, 8, .7, 1.2, .5); c.draw(box(244, 570, 160, 54, 6), 0xC9A878); c.hatch(box(244,570,160,54), SOFT, 8, .7, 1.2, .5)
@thing('cabinet', 460, 520)
def _(c):
    W = 0xB07B58; c.draw(box(20, 226, 420, 274, 6), W, dye=.5); c.hatch(box(20,226,420,274), W, 12, 1.57, 1.3, .35, dye=.3)
    for x in (40, 236): c.draw(box(x, 250, 184, 226, 4), W, dye=.6); q = box(x+18, 268, 148, 190, 2); c.draw(q, 0xFBF3E0); c.pen([[(x+18+148*t,268),(x+18+148*t,458)] for t in (.33,.67)]+[[(x+18,268+190*t),(x+166,268+190*t)] for t in (.25,.5,.75)], W, 4, .3, dye=.4)
    for x in (214, 246): c.draw(ellipse(x, 364, 14, 26), 0x4A3A36, width=1.2)
    for x in (30, 396): leg(c, x, 496, 34, 22, W, .4)
    c.draw(box(8, 208, 444, 26, 6), W, dye=.55); c.draw(poly((150,166),(330,166),(312,208),(168,208)), 0x5C7F96); c.foliage(240, 160, 130, 16, [0x7D8F5A,0x93A66B], 14, 12)
    c.pen([[(236,166),(250,130,214,104),(180,84,212,54)],[(222,112),(270,100,300,72)]], 0x7A5140, 15, .35, taper=(0,.7)); c.foliage(204, 48, 140, 64, GREENS, 34, 19); c.foliage(312, 78, 110, 48, GREENS, 24, 17); c.foliage(150, 108, 76, 32, GREENS, 14, 14)
@thing('chest', 460, 420)
def _(c):
    W = 0xA9704C; tabletop(c, 460, 40, 56, 26, W, .56, 12); q = box(12, 104, 436, 300, 4); c.draw(q, W, dye=.48); c.hatch(q, W, 11, 0, 1.2, .4, dye=.3)
    for x, y, w, h in ((26,118,200,76),(234,118,200,76),(26,204,408,88),(26,302,408,88)):
        c.draw(box(x,y,w,h,4), W, dye=.58)
        for hx in ((x+w/2,) if w < 300 else (x+w*.25,x+w*.75)): c.draw(ellipse(hx, y+h*.45, 30, 30), 0x4A4240, width=1.4); c.pen([[(hx-22,y+h*.5),(hx-20,y+h*.8,hx,y+h*.8),(hx+20,y+h*.8,hx+22,y+h*.5)]], 0x3A3230, 4.5, .3)
        for cx in (x+3, x+w-17): c.wash(box(cx, y+3, 14, 14, 2), 0x4A4240, wob=.4)
@thing('wallShelf', 400, 116)
def _(c):
    for x in (70, 306): c.draw([(x,60),(x+24,60),(x+20,104,x+2,112),(x,60)], WOOD, dye=.42)
    tabletop(c, 400, 32, 40, 16, WOOD, .56, 16)
@thing('floorCushion', 340, 116)
def _(c):
    q = [(40,30),(170,0,300,30),(344,50,328,86),(170,130,12,86),(-4,50,40,30)]; c.draw(q, 0xD78A93, dye=.5); c.pen([[(16,80),(170,116,324,80)]], 0, 2, dye=.22); c.pen([[(170,54),(90,40,44,34)],[(170,54),(250,40,296,34)],[(170,54),(100,70,30,80)],[(170,54),(240,70,310,80)]], 0, 1.6, dye=.28, alpha=.6)
    c.draw(ellipse(170, 54, 18, 12), 0xF3D9A2, width=1.4)
    for x, y in ((14,88),(326,88)): c.pen([[(x,y),(x+d,y+22)] for d in (-7,-2,3,8)], 0xF3D9A2, 3, .3)
@thing('rug', 920, 300, 1.6)
def _(c):
    c.draw(ellipse(460,150,900,280), 0xD9A08C, dye=.5); r = c.rng; c.draw(ellipse(460,148,740,220), 0xFBF0DC); c.draw(ellipse(460,148,640,184), 0xD9A08C, dye=.6); c.draw(ellipse(460,148,300,86), 0xFBF0DC)
    for a in np.linspace(0,6.28,17)[:-1]: c.flower(460+np.cos(a)*245, 148+np.sin(a)*68, 20, 0xFBF0DC, 0xE9B64C, turn=a)
    c.pen([[(460+np.cos(a)*446,150+np.sin(a)*138),(460+np.cos(a)*462,150+np.sin(a)*150)] for a in np.linspace(0,6.28,110)], 0xF6E6CC, 4, .4); c.flower(460, 146, 40, 0xE8A9A0)
    c.hatch(ellipse(460,148,640,184), 0, 9, 0, 1.2, .35, dye=.36)
@thing('foldingScreen', 540, 500)
def _(c):
    for i in range(3):
        x = 10+i*176; a, b = (18, 0) if i % 2 == 0 else (0, 18); q = poly((x,a),(x+168,b),(x+168,492-b),(x,492-a)); c.draw(q, 0x9C6B52, dye=.45); p = poly((x+14,a+16),(x+154,b+16),(x+154,474-b),(x+14,474-a)); c.draw(p, 0xFBF0DA)
        with c.clip(p):
            c.wash([(x,400),(x+80,360,x+180,400),(x+180,500),(x,500),(x,400)], 0xA9C3B4, wet=.4); c.glow(x+90, 90, 180, 120, 0xF6D9A8, .5)
    c.pen([[(20,150),(180,120,300,176),(420,226,520,170)],[(180,130),(230,90,270,84)],[(330,190),(380,250,430,262)],[(100,136),(120,180,160,196)]], 0x6B4636, 9, .35, taper=(0,.7))
    for x, y, r in ((60,140,20),(120,126,17),(160,196,20),(230,96,18),(272,84,22),(250,150,16),(330,186,22),(384,232,17),(430,262,22),(470,196,20),(512,172,17),(190,130,15)): c.flower(x, y, r, 0xF2A3B2, turn=x)
    c.pen([[(380,90),(400,74,416,92),(434,76,452,88)]], 0x5B4A46, 4); c.pen([[(300,330),(320,316,336,332),(352,318,368,328)]], 0x5B4A46, 3.4)
@thing('paperLamp', 270, 500)
def _(c):
    for x in (44, 206): c.pen([[(x,30),(x-(8 if x<100 else -8),492)]], DARKWOOD, 11, .25, taper=(0,0))
    q = box(40, 40, 190, 380, 16); c.draw(q, 0xFFEBC0, dye=.62); c.glow(135, 240, 200, 330, 0xFFD98A, .55)
    for y in range(76, 410, 34): c.pen([[(42,y),(135,y+6,228,y)]], 0, 2, dye=.3, alpha=.7)
    c.draw(box(30, 26, 210, 20, 5), DARKWOOD); c.draw(box(30, 414, 210, 20, 5), DARKWOOD); c.pen([[(40,460),(230,460)]], DARKWOOD, 8, .25, taper=(0,0))
@thing('nightstand', 330, 440)
def _(c):
    for x in (54, 244): c.draw(poly((x,380),(x+30,380),(x+24,436),(x+8,436)), WOOD, dye=.4)
    c.draw(box(36, 236, 258, 150, 8), OAK, dye=.5); c.draw(box(52, 256, 226, 52, 6), OAK, dye=.62); c.draw(box(52, 318, 226, 54, 6), OAK, dye=.62)
    for y in (282, 345): c.draw(ellipse(165, y, 20, 18), 0xE2B65A, width=1.4)
    c.draw(box(22, 220, 286, 24, 6), OAK, dye=.56); c.glow(165, 130, 300, 230, 0xFFE2A0, .45); c.draw([(140,216),(150,170,144,120),(186,120),(180,170,192,216),(140,216)], 0xFFF1D6); face(c, 165, 168, .8)
    c.draw([(50,130),(54,16,165,14),(276,16,280,130),(165,164,50,130)], 0xE27A72)
    for x, y, r in ((110,86,34),(170,50,30),(224,96,36),(166,118,24)): c.draw(ellipse(x,y,r,r*.86), 0xFFF6E6, width=1.4)
@thing('toadstool', 330, 380)
def _(c):
    c.draw([(90,370),(76,260,106,180),(224,180),(254,260,240,370),(165,384,90,370)], 0xFBEBD0); c.draw([(134,374),(132,290,165,288),(198,290,196,374),(134,374)], 0xA9704C); c.draw(ellipse(184,336,9,9), 0xE2B65A, width=1); c.draw(ellipse(216,254,34,36), 0xBFDCE6); c.pen([[(216,236),(216,272)],[(199,254),(233,254)]], SOFT, 2.4)
    c.draw([(14,196),(10,24,165,14),(320,24,316,196),(240,232,165,230),(90,232,14,196)], 0xD9655C)
    for x, y, r in ((80,150,44),(150,66,40),(236,110,50),(160,176,32),(284,176,28)): c.draw(ellipse(x,y,r,r*.84), 0xFFF6E6, width=1.6)
    c.foliage(70, 366, 100, 24, GREENS, 14, 13); c.foliage(270, 368, 90, 20, GREENS, 12, 12); c.flower(292, 350, 12)
@thing('surfboard', 270, 640)
def _(c):
    q = [(135,8),(250,140,244,360),(236,540,180,620),(135,640,90,620),(34,540,26,360),(20,140,135,8)]; c.draw(q, 0xF7E3BE, dye=.6)
    with c.clip(q):
        c.wash([(0,380),(80,330,140,390),(200,440,270,380),(270,470),(200,520,140,470),(80,420,0,470),(0,380)], 0x7FB6CC); c.wash([(0,470),(80,420,140,470),(200,520,270,470),(270,520),(200,566,140,520),(80,470,0,520),(0,470)], 0xF2A3A0); c.pen([[(135,10),(135,636)]], 0, 3, dye=.25)
    c.flower(135, 200, 46, 0xF4A9A6, 0xE9B64C); c.leaf(180, 214, 50, .5); c.leaf(90, 214, 50, 2.6); shine(c, [(60,180),(48,280,56,360)])
@thing('blossomTree', 460, 680)
def _(c):
    c.pen([[(230,590),(214,470,240,380),(262,300,220,220)],[(236,420),(300,360,340,280)],[(236,380),(160,340,130,270)]], 0x7A5140, 24, .3, taper=(0,.6)); P = [0xF5B9C6,0xF9CFD6,0xEE9FB2,0xFCE1E4]
    for x, y, w, h, n in ((230,170,330,230,70),(130,260,200,130,34),(336,250,200,150,36)):
        c.foliage(x, y, w, h, P, n, 30)
    for i in range(26): a, q = c.rng.uniform(0,6.28), c.rng.uniform(0,1)**.5; c.flower(230+np.cos(a)*q*180, 200+np.sin(a)*q*120, c.rng.uniform(11,17), P[i % 4], turn=a)
    pot(c, 230, 672, 210, 92, 0x7F9FB4, .5); c.foliage(230, 566, 150, 18, [0x8D9A62], 12, 12)
@thing('twinkle', 460, 680)
def _(c):
    c.draw(box(206, 540, 48, 70), 0x7A5140); pot(c, 230, 674, 190, 76, 0xC9626B, .5); F = [0x6E9674,0x5C8565,0x83A987]
    for y, w, h in ((500,400,150),(390,320,140),(280,240,130),(180,150,110)):
        q = [(230,y-h),(230-w*.2,y-h*.4,230-w/2,y),(230-w*.25,y+26,230,y+18),(230+w*.25,y+26,230+w/2,y),(230+w*.2,y-h*.4,230,y-h)]; c.draw(q, F[y//110 % 3], wet=.35, grain=.2); c.hatch(q, 0x3F6148, 9, 1.3, 1.6, .45)
    for i, y in enumerate((210, 310, 420, 520)):
        w = 60+i*44; c.pen([[(230-w,y-20),(230,y+18,230+w,y-24)]], 0xF3D9A2, 3)
        for t in np.linspace(-1,1,5+i): x = 230+w*t; yy = y+4-22*t*t; c.glow(x, yy, 40, 40, 0xFFE39A, .7); c.draw(ellipse(x, yy, 17, 17), [0xE58AA0,0xF1C35B,0x8DB9DE][int(t*7) % 3], width=1.2)
    c.glow(230, 52, 130, 130, 0xFFE39A, .7); c.draw(around(230, 54, 42, 10, .45), 0xF4C95D)

# ---------- desk things

@thing('books', 200, 150, 3)
def _(c):
    for y, x, w, h, col in ((112,10,180,34,0x9DB8D2),(80,20,164,32,0xF0C3C6),(50,14,170,30,0xB9D1B0)): c.draw(box(x,y,w,h,6), col); c.draw(box(x+w-26,y+5,24,h-10,2), 0xFFF8E8, width=1.2); c.pen([[(x+w-24,y+h*t),(x+w-4,y+h*t)] for t in (.35,.5,.65)], SOFT, .9, alpha=.5); c.pen([[(x+16,y+5),(x+16,y+h-5)]], 0xFFF8E8, 3)
    c.draw([(60,50),(56,34,80,30),(130,28,140,50),(60,50)], 0xF7E3BE); c.leaf(92, 32, 24, -1.2); c.flower(120, 34, 13)
@thing('mug', 130, 130, 3)
def _(c):
    c.pen([[(98,54),(132,50,126,84),(118,106,94,100)]], INK, 13, .1, 1, (0,0)); c.pen([[(98,54),(132,50,126,84),(118,106,94,100)]], 0xFFF6E6, 9, .1, 1, (0,0)); c.draw([(14,34),(104,34),(104,104),(98,126,59,126),(20,126,14,104),(14,34)], 0xFFF6E6); c.draw(ellipse(59,34,90,22), 0xA9704C)
    for x in (28, 90): c.draw(poly((x-13,36),(x,12),(x+13,36)), 0xFFF6E6, width=1.6)
    face(c, 59, 74, .9); c.pen([[(16,78),(30,80)],[(16,88),(30,86)],[(102,78),(88,80)],[(102,88),(88,86)]], SOFT, 1.4)
@thing('lamp', 230, 320, 3)
def _(c):
    c.glow(115, 150, 230, 230, 0xFFE7A8, .5); c.draw(ellipse(115, 296, 130, 36), 0xB98253); c.draw([(104,290),(108,220,104,160),(126,160),(122,220,126,290),(104,290)], 0xCF9C68)
    c.draw([(60,30),(115,16,170,30),(212,150),(115,184,18,150),(60,30)], 0xA9C593); c.pen([[(60+(110)*t,28),(18+194*t,152)] for t in (.2,.4,.6,.8)], 0x6B8C5A, 1.6, alpha=.6); c.pen([[(20,148),(115,180,210,148)]], 0xFFF6E6, 5); face(c, 115, 104, 1.1)
@thing('bunny', 190, 200, 3)
def _(c):
    for k in (-1, 1): x = 95+k*30; c.draw([(x-14,84),(x-24+k*4,10,x+k*4,8),(x+24+k*4,10,x+14,84),(x-14,84)], 0xFFF8EE); c.wash(ellipse(x+k*3, 46, 14, 52, k*.05), 0xF4B7C2, wob=.5)
    c.draw([(95,66),(186,64,182,140),(180,196,95,196),(10,196,8,140),(4,64,95,66)], 0xFFF8EE); face(c, 95, 124, 1.4); c.draw(ellipse(60,186,44,22), 0xFFF8EE, width=1.6); c.draw(ellipse(130,186,44,22), 0xFFF8EE, width=1.6)
@thing('sakura', 230, 260, 3)
def _(c):
    c.pen([[(120,212),(134,170,100,146),(70,122,96,84)],[(108,150),(160,140,176,104)]], 0x7A5140, 13, .3, taper=(0,.6)); P = [0xF5B9C6,0xF9CFD6,0xEE9FB2]
    for x, y, w, h in ((92,66,140,84),(176,92,96,60),(46,118,70,42)): c.foliage(x, y, w, h, P, 26, 17)
    for i in range(12): c.flower(c.rng.uniform(34,196), c.rng.uniform(34,122), 10, P[i % 3], turn=i)
    c.draw(poly((36,206),(194,206),(178,250),(52,250)), 0x6F94AC); c.draw(box(28, 198, 174, 16, 4), 0x6F94AC); c.foliage(115, 200, 110, 12, [0x8D9A62], 10, 9)
@thing('fish', 200, 190, 3)
def _(c):
    b = [(54,24),(146,24),(206,60,192,122),(178,180,100,182),(22,180,8,122),(-6,60,54,24)]; c.wash(b, 0xE6F2F2, alpha=.75)
    with c.clip(b): c.wash([(0,66),(50,58,100,68),(150,76,200,64),(200,190),(0,190),(0,66)], 0xA9D3DE, wet=.35); c.foliage(100, 176, 150, 16, [0xD9C6A0,0xC9B48C], 20, 9); c.pen([[(44,172),(34,130,50,96)],[(54,172),(64,140,56,114)]], 0x7A9E63, 6)
    c.draw([(78,114),(84,86,124,94),(150,104,140,122),(124,144,92,136),(80,130,78,114)], 0xEE8A55); c.draw([(84,116),(56,92,48,108),(56,118,46,134),(60,142,84,120)], 0xF3A877, width=1.4); c.wash(ellipse(128,108,7,8), 0x3A2420, wob=0); c.outline(b, INK, 2.2); c.outline(ellipse(100,26,96,18), INK, 2); shine(c, [(30,80),(20,110,30,138)])
    for x, y, r in ((150,86,8),(158,72,6),(152,60,5)): c.outline(ellipse(x,y,r), 0xFFFFFF, 1.6, 1)
@thing('shelf', 230, 220, 3)
def _(c):
    c.draw(box(10, 14, 210, 198, 6), WOOD); c.draw(box(24, 28, 182, 170, 3), 0x8A5A3E)
    for y in (106, 196): books(c, 30, y, 118 if y < 150 else 90, 66, SPINES if y < 150 else SPINES[3:]+SPINES[:3]); c.draw(box(20, y-2, 190, 10, 2), OAK, width=1.4)
    pot(c, 178, 102, 42, 28); c.foliage(178, 60, 46, 34, GREENS, 12, 9); c.draw(ellipse(164, 172, 60, 46), 0xFFF6E6); face(c, 164, 168, .6)
@thing('kitten', 200, 140, 3)
def _(c):
    c.draw([(30,130),(-6,70,60,44),(130,26,180,72),(204,110,176,130),(100,142,30,130)], 0xF3C58E); c.pen([[(90,46),(96,66)],[(114,44),(118,66)],[(138,50),(138,70)]], 0xC98A4E, 6, .4)
    for x in (30, 84): c.draw(poly((x-16,74),(x,38),(x+16,72)), 0xF3C58E)
    c.draw(ellipse(58, 94, 100, 74), 0xF6CF9E); c.pen([[(34,92),(42,100,50,92)],[(66,92),(74,100,82,92)]], 0x3A2420, 2.6); c.pen([[(54,104),(58,108,62,104)]], 0x3A2420, 2); c.glow(30, 106, 24, 14, 0xEE7F88, .8); c.glow(88, 106, 24, 14, 0xEE7F88, .8)
    c.pen([[(180,118),(140,142,92,130)]], INK, 21, .1, 1); c.pen([[(180,118),(140,142,92,130)]], 0xF3C58E, 17, .1, 1)
@thing('flowers', 230, 320, 3)
def _(c):
    c.pen([[(112,220),(100,160,74,110)],[(116,220),(118,150,130,76)],[(120,220),(150,170,172,130)]], 0x6E9158, 7, .3, taper=(0,0)); c.leaf(100, 180, 50, 3.6); c.leaf(130, 176, 50, -.3)
    for x, y, r in ((68,96,46),(134,56,52),(176,126,42)):
        for a in np.linspace(0,6.28,14)[:-1]: q = ellipse(x+np.cos(a)*r*.68, y+np.sin(a)*r*.68, r*.72, r*.34, a); c.wash(q, 0xF3BE4A, edge=.3, wob=.4); c.outline(q, 0xB97F2A, 1.1, 1)
        c.draw(ellipse(x,y,r*.86), 0x8A5A3E, width=1.4); c.hatch(ellipse(x,y,r*.8), 0x4A2C22, 5, .8, 1.4, .6)
    b = [(70,204),(62,250,70,300),(114,318,158,300),(166,250,158,204),(114,216,70,204)]; c.draw(b, 0xDCEAEA); c.pen([[(66,250),(114,262,162,250)]], 0xE58AA0, 8, .3); shine(c, [(80,224),(76,260,82,290)])
@thing('globe', 200, 250, 3)
def _(c):
    c.draw(ellipse(100, 232, 110, 26), WOOD); c.draw(box(92, 192, 16, 38), WOOD); c.pen([[(38,42),(-14,130,62,186),(130,214,172,160)]], 0xC79A45, 9, .25, taper=(0,0)); g = ellipse(104, 100, 152, 152); c.draw(g, 0xA9D3DE)
    with c.clip(g):
        for q in ([(40,60),(80,30,110,52),(100,84,76,92),(50,100,40,60)], [(120,80),(170,64,184,100),(160,140,130,122),(112,104,120,80)], [(70,120),(100,116,96,150),(84,172,70,120)]): c.wash(q, 0x9DBB7E, edge=.4); c.outline(q, 0x5F7A52, 1.2, 1)
    shine(c, [(48,86),(52,62,72,48)])
@thing('moon', 200, 230, 3)
def _(c):
    c.glow(100, 96, 220, 210, 0xFFE7A8, .55); c.draw(poly((52,220),(66,178),(134,178),(148,220)), OAK); m = ellipse(100, 98, 166, 166); c.draw(m, 0xFBE3A4)
    for x, y, r in ((62,66,30),(132,60,20),(140,128,34),(84,142,20)): c.wash(ellipse(x,y,r,r*.86), 0xEBC777, edge=.4)
    face(c, 98, 100, 1.4)
@thing('tulips', 200, 250, 3)
def _(c):
    for x, y, col in ((56,64,0xF2A3B5),(102,40,0xF4C95D),(146,68,0xE77E86)):
        c.pen([[(100+(x-100)*.3,190),(x,140,x,y+20)]], 0x6E9158, 6, .3, taper=(0,0)); c.draw([(x-22,y-16),(x-10,y-4),(x,y-26),(x+10,y-4),(x+22,y-16),(x+30,y+26,x,y+30),(x-30,y+26,x-22,y-16)], col)
    c.leaf(94, 188, 84, -2.1); c.leaf(108, 188, 84, -1.0); pot(c, 100, 244, 116, 62, 0xF4DDBB); c.pen([[(60,212),(100,220,140,212)]], 0xE58AA0, 5)
@thing('melon', 200, 150, 3)
def _(c):
    c.draw(ellipse(100, 128, 190, 36), 0xDCEAEA); q = [(14,112),(100,150,186,112),(150,40,100,8),(50,40,14,112)]; c.draw(q, 0xE9707C); c.pen([[(16,112),(100,148,184,112)]], 0xFBF3E0, 14, .15, 1, (0,0)); c.pen([[(14,120),(100,158,186,120)]], 0x7A9E63, 13, .2, 1, (0,0))
    for x, y in ((70,70),(100,46),(130,72),(100,88),(60,98),(140,100)): c.wash(ellipse(x,y,7,12), 0x4A2C22, wob=0)
@thing('pumpkins', 200, 150, 3)
def _(c):
    for x, y, w, col in ((66,92,124,0xE8924A),(148,106,92,0xF0B35C)):
        h = w*.8
        for d in (-.3,.3,0): c.draw(ellipse(x+d*w*.8, y, w*.5, h), col, width=1.7)
        c.pen([[(x,y-h*.5),(x+2,y-h*.72,x+14,y-h*.78)]], 0x6E7F4A, 9, .3, taper=(0,0))
    face(c, 66, 92, 1); c.leaf(112, 50, 34, -.4)
@thing('snowglobe', 200, 230, 3)
def _(c):
    c.draw(poly((34,174),(166,174),(180,222),(20,222)), 0xC9626B); c.pen([[(28,200),(172,200)]], 0xF4C95D, 4); g = ellipse(100, 94, 172, 172); c.draw(g, 0xD5E8F2)
    with c.clip(g):
        c.wash([(0,140),(60,112,110,136),(160,150,200,126),(200,200),(0,200),(0,140)], 0xFFFFFF); 
        for x, y, h in ((64,132,70),(140,136,54)): c.draw(poly((x,y-h),(x-h*.36,y),(x+h*.36,y)), 0x6E9674, width=1.5)
        c.draw(box(88,108,34,30), 0xF4DDBB, width=1.4); c.draw(poly((82,110),(105,88),(128,110)), 0xD9655C, width=1.4)
        for _ in range(26): c.wash(ellipse(c.rng.uniform(20,180), c.rng.uniform(20,130), 6), 0xFFFFFF, wob=0)
    shine(c, [(34,90),(38,56,64,36)])
@thing('trophy', 200, 230, 3)
def _(c):
    c.draw(box(54, 190, 92, 34, 4), DARKWOOD); c.draw(poly((86,150),(114,150),(124,190),(76,190)), 0xF1C35B)
    for k in (-1, 1): c.pen([[(100+k*50,50),(100+k*104,46,100+k*80,96),(100+k*66,120,100+k*36,122)]], 0xDDA83E, 11, .2, taper=(0,0))
    c.draw([(44,24),(156,24),(160,120,100,156),(40,120,44,24)], 0xF4C95D); c.draw(ellipse(100,26,114,20), 0xFBE3A4); c.draw(around(100, 80, 28, 10, .45), 0xFFF6E6); shine(c, [(60,50),(60,90,76,116)])

# ---------- treats, and what lies on a table

@thing('onigiri', 150, 140, 3)
def _(c):
    c.draw([(75,8),(98,8,140,92),(150,128,112,130),(38,130),(0,128,10,92),(52,8,75,8)], 0xFFFCF4); c.draw(box(48, 80, 54, 52, 4), 0x3F4A3E); c.pen([[(40,56),(46,60)],[(100,50),(106,56)],[(70,34),(76,30)],[(28,96),(32,102)],[(118,92),(124,98)]], 0xC9BBA4, 2, alpha=.7); face(c, 75, 62, .8)
@thing('matcha', 170, 130, 3)
def _(c):
    c.draw([(10,44),(16,120,60,124),(110,124),(154,120,160,44),(10,44)], 0x6B8398); c.hatch([(10,44),(16,120,60,124),(110,124),(154,120,160,44),(10,44)], 0xF6EFE6, 12, .3, 1.8, .4); c.draw(ellipse(85,44,152,38), 0x5B7186); c.wash(ellipse(85,46,134,28), 0xA5BE6A); c.pen([[(50,46),(80,38,110,48)],[(70,54),(96,58,120,50)]], 0xDCE8B4, 3); c.wash(ellipse(66,44,8,5), 0xF0F6D6, wob=0)
@thing('dango', 150, 190, 3)
def _(c):
    c.pen([[(75,20),(75,184)]], 0xC79A62, 8, .2, taper=(0,0))
    for y, col in ((38,0xF4B0BE),(84,0xFFF8EA),(130,0xB3CC8A)): c.draw(ellipse(75,y,58,52), col); c.pen([[(56,y-8),(60,y-18,72,y-20)]], 0xFFFFFF, 4, .5, .8)
    face(c, 75, 84, .7)
@thing('taiyaki', 190, 130, 3)
def _(c):
    q = [(14,66),(40,10,104,22),(130,30,142,54),(182,24),(170,66),(184,108),(142,82),(126,112,90,114),(34,118,14,66)]; c.draw(q, 0xD9964F, wet=.35)
    with c.clip(q): c.pen([[(x,y),(x+10,y+12,x+20,y)] for y in (38,56,74,92) for x in range(64+(y//18 % 2)*10,140,20)], 0x9A5F2C, 2.4); c.glow(80, 40, 130, 50, 0xF6CE92, .6)
    c.wash(ellipse(40,56,9,10), 0x4A2C22, wob=0); c.pen([[(16,74),(26,80,34,74)]], 0x7A4520, 2.4); c.pen([[(148,56),(170,42)],[(150,68),(172,68)],[(148,78),(170,92)]], 0x9A5F2C, 2.4)
@thing('berryMilk', 130, 190, 3)
def _(c):
    c.pen([[(76,60),(96,4)]], 0xE58AA0, 9, .1, 1, (0,0)); q = [(20,52),(110,52),(102,176),(65,190,28,176),(20,52)]; c.draw(q, 0xF6BCC8)
    with c.clip(q): c.wash(box(0,130,130,60), 0xE77E90, fade=(190,120)); 
    c.draw(ellipse(65,52,90,20), 0xFFF1F2); c.draw([(20,50),(36,28,54,40),(70,16,88,38),(110,36,110,52),(65,64,20,50)], 0xFFFDF8); c.draw([(44,34),(48,10,64,16),(78,22,60,44),(48,46,44,34)], 0xE05A68, width=1.6); c.leaf(56, 18, 16, -.6); face(c, 65, 106, .8)
@thing('ramen', 210, 170, 3)
def _(c):
    c.draw([(10,64),(20,150,70,158),(140,158),(190,150,200,64),(10,64)], 0xC9524E); c.pen([[(22,102),(105,122,188,102)]], 0xFBEBD0, 7); c.draw(ellipse(105,64,192,54), 0xFBF0DA); b = ellipse(105,66,170,42); c.wash(b, 0xE6B061)
    with c.clip(b): c.pen([[(20,60+i*5),(70,46+i*6,110,64+i*4),(150,80,196,58+i*4)] for i in range(7)], 0xFBE3A4, 5, .2)
    c.draw(ellipse(70,58,44,28), 0xFFFCF4, width=1.6); c.wash(ellipse(70,58,20,13), 0xF1A93E, wob=.3); c.draw(poly((126,24),(166,30),(160,72),(122,66)), 0x3F4A3E, width=1.5); c.draw(ellipse(112,72,34,20), 0xFFF6F2, width=1.5); c.pen([[(104,72),(112,64,118,72),(114,78,110,74)]], 0xE77E90, 2.6); c.pen([[(150,70),(204,2)],[(162,74),(212,14)]], 0x9A5F2C, 6, .2, taper=(0,0))
@thing('nap', 190, 150, 3)
def _(c):
    c.draw([(30,60),(94,44,162,58),(186,64,180,104),(178,140,150,138),(90,148,36,138),(8,136,12,100),(6,66,30,60)], 0xBFD0EA); c.pen([[(30,110),(94,124,164,108)]], 0x7F92B4, 2); c.draw([(40,78),(60,62,94,78),(130,62,150,78),(154,106,122,106),(104,104,94,92),(84,104,66,106),(36,106,40,78)], 0x6B6FA6); c.pen([[(54,86),(66,96,78,86)],[(112,86),(124,96,136,86)]], 0xFBF0DA, 3.4)
    for x, y, z in ((124,44,12),(148,26,16),(172,6,10)): c.pen([[(x-z*.5,y-z*.4),(x+z*.5,y-z*.4),(x-z*.5,y+z*.6),(x+z*.5,y+z*.6)]], 0x6B6FA6, 4, .2, taper=(0,0))
@thing('notebook', 240, 96, 3)
def _(c):
    for k in (-1, 1): q = [(120,20),(120+k*50,2,120+k*100,16),(120+k*114,84),(120+k*56,70,120,90),(120,20)]; c.draw(q, 0xFFFBF0, width=1.7); c.pen([[(120+k*14,30+i*12),(120+k*56,16+i*12,120+k*98,28+i*12)] for i in range(4)], 0x9FB2C6, 1.4, alpha=.7)
@thing('storybook', 260, 130, 3)
def _(c):
    for k in (-1, 1): q = [(130,18),(130+k*56,-2,130+k*118,18),(130+k*124,112),(130+k*60,92,130,118),(130,18)]; c.draw(shift(q,0,8), 0xC9626B); c.draw(q, 0xFFFBF0, width=1.7); c.pen([[(130+k*16,34+i*13),(130+k*60,18+i*13,130+k*108,32+i*13)] for i in range(5)], 0xB3A493, 1.5, alpha=.7)
@thing('dream', 120, 110, 3)
def _(c):
    for x, y, z in ((26,84,24),(60,52,32),(98,18,26)): c.pen([[(x-z*.5,y-z*.5),(x+z*.5,y-z*.5),(x-z*.5,y+z*.5),(x+z*.5,y+z*.5)]], 0x6B6FA6, 6, .15, 1, (0,0))

# ---------- chairs, on the buddies’ own 400 by 480 paper

@thing('chair-tea', 400, 480, 1.5)
def _(c): c.draw([(70,400),(200,372,330,400),(372,420,356,452),(200,500,44,452),(28,420,70,400)], 0x7D6CA0); c.draw(ellipse(200,428,22,14), 0xF3D9A2); c.pen([[(200,428),(120,412,78,404)],[(200,428),(280,412,322,404)]], 0x54466F, 2)
@thing('chair-cafe', 400, 480, 1.5)
def _(c):
    q = [(96,460),(84,260,140,200),(200,150,260,200),(316,260,304,460)]
    for w, col in ((20,INK),(14,0x9A6440)): c.pen([q], col, w, .1, 1, (0,0))
    q = [(136,440),(130,300,160,254),(200,220,240,254),(270,300,264,440)]
    for w, col in ((13,INK),(8,0xB07B50)): c.pen([q], col, w, .1, 1, (0,0))
    c.draw(ellipse(200, 446, 236, 44), 0xD9B07C); c.hatch(ellipse(200,446,226,36), SOFT, 7, .7, 1.4, .6)
@thing('chair-library', 400, 480, 1.5)
def _(c):
    for x in (86, 290): c.draw(box(x, 200, 26, 276, 6), DARKWOOD)
    c.draw([(80,210),(200,170,322,210),(322,256),(200,226,80,256),(80,210)], 0x9A6440)
    for x in (134, 170, 206, 242): c.draw(box(x, 240, 20, 190, 4), 0x9A6440, width=1.6)
    c.draw([(84,420),(200,404,316,420),(330,456),(200,470,70,456),(84,420)], 0x5F8A72)
@thing('chair-hall', 400, 480, 1.5)
def _(c): c.draw(box(40, 232, 320, 150, 26), 0xC98F5C); c.hatch(box(40,232,320,150), SOFT, 9, 0, 1.3, .4); c.draw(box(180, 380, 40, 60), 0x6B4636); c.draw(box(50, 424, 300, 36, 14), 0xB97F50)

def draw(name):
    f, w, h, s = THINGS[name]; c = Canvas(w, h, s); f(c); c.save('Things/'+name); return name
if __name__ == '__main__':
    want = [n for n in THINGS if not sys.argv[1:] or any(n.startswith(a) for a in sys.argv[1:])]
    with Pool() as pool: print(len(pool.map(draw, want, 1)), 'things')
