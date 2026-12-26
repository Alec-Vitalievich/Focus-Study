#!/usr/bin/env python3
"""Paints the rooms and the town into Artwork/Scenes. A room is 2000 wide and 1333 tall, and its floor begins at 800.
The town is 2000 wide and 3000 tall. Its streets match TownMap.town in the app."""
import sys
from multiprocessing import Pool
from canvas import *
from things import books, SPINES, pot, GREENS, WOOD, OAK, DARKWOOD
SCENES = {}
PAPER = 0xFBF3E4
SPRING, TEAL, DEEP, BLOSSOM = [0xC9CF5E,0xA9BF55,0x8FB04E,0xDDD67A], [0x7FB3B0,0x6A9FB0,0x8FC0B4,0x5E8CA6], [0x5F8A55,0x4B7550,0x7BA05E], [0xF5B9C6,0xF9D2D8,0xEE9FB2,0xFCE4E6]
def scene(name, w=2000, h=1333, s=1):
    def keep(f): SCENES[name] = (f, w, h, s); return f
    return keep

def dabs(c, x, y, w, h, colors, n=260, size=11, rough=.5):
    """Leaves, dabbed on in clumps with the paper showing between them."""
    r = c.rng; groups = [[] for _ in colors]; clumps = [(x+np.cos(a)*q*w/2, y+np.sin(a)*q*h/2) for a, q in zip(r.uniform(0,6.28,max(5,n//16)), r.uniform(0,1,max(5,n//16))**.55)]
    for i in range(n):
        cx, cy = clumps[i % len(clumps)]; z = size*r.uniform(.5,1.5); px, py = cx+r.normal(0,w*.075), cy+r.normal(0,h*.07)
        k = int(np.clip((py-y)/h*len(colors)*.8+len(colors)*.45+r.normal(0,.8), 0, len(colors)-1)); groups[k].append(ellipse(px, py, z*1.7, z, r.uniform(-.9,.9)))
    for g, col in zip(groups, colors):
        if g: c.wash(g, col, wet=.35, grain=.12, edge=.3, wob=1.8, alpha=.88)
def tree(c, x, base, w, h, colors, trunk=0x6B4C3C, n=420, size=12):
    r = c.rng; top = base-h; cy = top+h*.36
    c.wash(ellipse(x, cy, w*.86, h*.6), colors[len(colors)//2], wet=.5, edge=.1, wob=14, alpha=.42)
    c.pen([[(x,base),(x-w*.03,base-h*.3,x+w*.02,cy)],[(x,base-h*.32),(x-w*.12,cy+h*.1,x-w*.26,cy-h*.02)],[(x,base-h*.36),(x+w*.13,cy+h*.08,x+w*.27,cy-h*.06)],[(x+w*.01,cy+h*.1),(x+w*.06,cy-h*.08,x-w*.03,cy-h*.22)]], trunk, max(4, w*.035), .3, .9, (0,.8))
    dabs(c, x, cy, w, h*.66, colors, n, size)
    c.pen([[(x+a*w*.4,cy+b*h*.3),(x+a*w*.4+c.rng.uniform(-14,14),cy+b*h*.3-12,x+a*w*.4+c.rng.uniform(-22,22),cy+b*h*.3-20)] for a, b in zip(r.uniform(-1,1,14), r.uniform(-.8,.8,14))], trunk, 1.6, .4, .6)
def bush(c, x, y, w, h, colors=DEEP, n=130, size=10):
    c.wash(ellipse(x, y-h/2, w*.9, h*.9), colors[0], wet=.45, wob=9, alpha=.5); dabs(c, x, y-h/2, w, h, colors, n, size)
def bamboo(c, x, y0, y1, lean, color=0x6FA25F, w=15):
    n = 7
    for i in range(n):
        a, b = y0+(y1-y0)*i/n, y0+(y1-y0)*(i+1)/n-5; f = lambda y: x+lean*((y-y0)/(y1-y0))**1.3
        c.wash([(f(a)-w/2,a),(f(a)+w/2,a),(f(b)+w/2,b),(f(b)-w/2,b),(f(a)-w/2,a)], color, wet=.4, edge=.35); c.pen([[(f(b)-w*.6,b+2),(f(b)+w*.6,b+2)]], 0x3F6A3E, 2.4)
        for _ in range(3): c.leaf(f(b), b, c.rng.uniform(46,84), c.rng.choice([-1,1])*c.rng.uniform(.2,1)+(3.14 if c.rng.random() < .5 else 0), [0x6FA25F,0x8DB95F,0x4B7F4F][int(c.rng.integers(3))], 0x3F6A3E)
def boards(c, y0, y1, color, line=SOFT, n=15, vy=420, cross=0, w=2000):
    c.wash(box(0, y0, w, y1-y0), color, wet=.28, grain=.14, edge=0, wob=0); lines = []
    for x in np.linspace(-w*1.1, w*2.1, n*2): t = (y0-vy)/(y1-vy); lines.append([(w/2+(x-w/2)*t,y0),(x,y1)])
    c.pen(lines, line, 2.2, .5, .7, (0,0), .5, step=14)
    if cross:
        for i in range(cross): y = y0+(y1-y0)*(i/cross)**1.7; c.pen([[(c.rng.uniform(0,w*.6),y),(c.rng.uniform(w*.6,w),y)]], line, 1.6, .6, .5, step=14)
    c.glow(w*.5, y1, w*1.1, (y1-y0)*.9, 0xFFF3D6, .28)
def wall(c, y1, color, dye=None, w=2000, wet=.3): c.wash(box(0,0,w,y1), color, dye, wet=wet, grain=.12, edge=0, wob=0)
def splash(c, n=60, w=2000, y=1333):
    for _ in range(n): c.wash(ellipse(c.rng.uniform(0,w), c.rng.uniform(0,y), c.rng.uniform(2,5)), 0xFFFFFF, wob=0, alpha=.7)
def shelf_of_books(c, x, y, w, h, tint=None):
    r = c.rng; end = x+w; cols = [0x9C5F48,0xC99A7A,0x7C6A60,0x8FB0CC,0xB9CADA,0xC98A3E,0x6F87A3,0xD8C6AE,0x9CB59A,0xB56A5C,0xE4D8C4,0x5E6B80,0xD9A9A6]
    while x < end-10:
        if r.random() < .07 and end-x > 130:                       # a pile lying down
            yy = y; bw = r.uniform(80,120)
            for _ in range(int(r.integers(3,6))): hh = r.uniform(13,20); c.draw(box(x+r.uniform(0,8), yy-hh, bw-r.uniform(0,14), hh, 2), cols[int(r.integers(len(cols)))], width=1.5, wet=.35); yy -= hh
            x += bw+6; continue
        bw, bh = r.uniform(15,34), h*r.uniform(.66,.95); lean = r.uniform(4,16) if r.random() < .06 else 0; q = poly((x+lean,y-bh),(x+bw+lean,y-bh),(x+bw,y),(x,y)); col = cols[int(r.integers(len(cols)))]
        c.draw(q, col, width=1.6, wet=.4, edge=.28); c.pen([[(x+4+lean*.8,y-bh*.84),(x+bw-4+lean*.8,y-bh*.84)],[(x+4,y-bh*.14),(x+bw-4,y-bh*.14)]], INK, 1.2, alpha=.7)
        if bw > 22 and r.random() < .5: c.pen([[(x+bw/2-3,y-bh*.6),(x+bw/2+4,y-bh*.54,x+bw/2-2,y-bh*.48),(x+bw/2-5,y-bh*.4,x+bw/2+3,y-bh*.34)]], 0xE2B65A if r.random() < .4 else INK, 1.7, alpha=.75)
        x += bw+lean*.4+1

@scene('Tea')
def _(c):
    wall(c, 820, 0xF7F6EC); c.glow(1000, 200, 1500, 700, 0xDCEBEA, .5)
    c.wash([(430,470),(620,330,760,440),(900,250,1060,430),(1250,300,1600,470),(1600,640),(430,640),(430,470)], 0xB9D3D4, wet=.5, wob=5, alpha=.55)
    tree(c, 900, 690, 560, 560, TEAL, 0x47433F, 520); tree(c, 1250, 700, 420, 420, TEAL[::-1], 0x47433F, 320, 11)
    # A garden house and a white wall with a round gate.
    c.draw(box(1130, 590, 480, 74), 0xFCF8EF); c.draw(poly((1110,592),(1620,592),(1610,572),(1120,572)), 0x5E6E7A); c.draw(ellipse(1330, 632, 84, 84), 0xA9CDB4)
    c.draw(box(760, 560, 270, 120), 0xE7DDCB); c.draw([(700,566),(740,540,770,470),(1020,470),(1050,540,1092,566),(900,584,700,566)], 0x4F5862, wet=.4); c.pen([[(780+i*24,474),(760+i*28,566)] for i in range(10)], 0x2F3338, 2.2)
    for x in (780, 862, 944): c.draw(box(x, 586, 62, 84), 0xBFD0D2); c.pen([[(x+31,588),(x+31,668)]], INK, 2)
    c.wash([(430,700),(900,680,1600,704),(1600,770),(430,770),(430,700)], 0xA6D3DE, wet=.4); c.pen([[(x,y),(x+90,y-3)] for x, y in zip(c.rng.uniform(450,1480,22), c.rng.uniform(712,760,22))], 0xFFFFFF, 3, .6, .8)
    tree(c, 560, 740, 420, 620, SPRING, 0x5A4A30, 460); 
    for x, w, h in ((520,300,120),(760,260,90),(1010,300,84),(1290,330,96),(1500,240,110)): bush(c, x, 786, w, h, SPRING+DEEP, 170)
    for x, l in ((1440,30),(1490,60),(1535,22)): bamboo(c, x, 60, 740, l)
    c.flower(960, 742, 12, 0xF4A9BA); c.flower(1010, 750, 12, 0xF4A9BA); c.flower(1220, 746, 12, 0xFBE3E6)
    # Reed screens on both sides.
    for x0, x1 in ((0,420),(1580,2000)):
        c.wash(box(x0, 0, x1-x0, 800), 0xF4E0C0, wob=0, edge=0); c.pen([[(x,0),(x+c.rng.uniform(-3,3),690)] for x in np.arange(x0+8,x1,12)], 0xB98663, 2.6, .55, .75, step=40)
        for y in (40,200,360,520,680): c.pen([[(x0,y),(x1,y)]], 0x8A4F3C, 9, .3, .9, (0,0), step=14)
        c.draw(box(x0, 690, x1-x0, 118), 0xB56B58, wet=.45); c.hatch(box(x0,690,x1-x0,118), 0x8A4F3C, 13, 0, 1.6, .4)
    for x in (406, 1566): c.draw(box(x, 0, 30, 808), 0x9A5C48)
    # Dark blinds with red tassels.
    for x, w, h in ((-10,470,150),(470,330,96),(820,380,116),(1220,320,90),(1560,450,176)):
        c.draw(box(x, -10, w, h), 0x5F5858, wet=.55); c.pen([[(x+2,y),(x+w-2,y+c.rng.uniform(-2,2))] for y in np.arange(4,h-10,9)], 0x322E30, 2.2, .45, .8, (0,0), step=22)
        for t in (.25,.78): tx = x+w*t; c.pen([[(tx,0),(tx,h+24)]], 0x322E30, 3, .3); c.draw([(tx-7,h+24),(tx-12,h+60,tx,h+74),(tx+12,h+60,tx+7,h+24),(tx-7,h+24)], 0xC9414F, width=1.5)
    boards(c, 800, 1333, 0xD9CBB4, n=13); c.pen([[(0,802),(2000,802)]], INK, 4, .4, .9, (0,0), step=14)
    q = poly((240,850),(1760,850),(1990,1240),(10,1240)); c.draw(q, 0x8A7461, wet=.45); p = poly((290,868),(1710,868),(1916,1214),(84,1214)); c.draw(p, 0xB9BE8C, wet=.35); c.hatch(p, 0x7E8658, 10, 0, 1.8, .5); c.pen([[(1000,868),(1000,1214)]], 0x6B5A48, 5, .4); splash(c)
@scene('Cafe')
def _(c):
    wall(c, 840, 0xF6E4C2, wet=.5); c.glow(500, 200, 900, 500, 0xFDF3DC, .6); c.glow(1500, 180, 900, 500, 0xEFCF9F, .4)
    for x, w in ((210,150),(620,150),(1230,150),(1620,150)):           # upstairs windows
        c.draw(box(x, 70, w, 190), 0xD5E0DC); c.pen([[(x+w/2,74),(x+w/2,256)],[(x+4,160),(x+w-4,160)]], INK, 3)
        for k in (-46, w): c.draw(box(x+k, 66, 46, 198), 0x7D9C97, wet=.4); c.pen([[(x+k+7,y),(x+k+39,y)] for y in range(80,256,15)], INK, 1.5, alpha=.6)
        c.pen([[(x-20,274),(x+w+20,274)]], INK, 5); bush(c, x+w/2, 278, w+40, 50, DEEP, 70, 8)
        for i in range(6): c.flower(x+i*w/5, 250+c.rng.uniform(-8,12), 10, [0xE8707F,0xF4A9BA,0xFBE3E6][i % 3])
    for x, w, name in ((130,760,'CAFÉ'),(1110,760,'PÂTISSERIE')):
        c.draw(box(x+20, 470, w-40, 340), 0x9A6A50, wet=.4)
        for i in range(4):
            px = x+44+i*(w-88)/4; pw = (w-88)/4-16; door = i == 2; c.draw(box(px, 500, pw, 300 if door else 230), 0x5C4A44 if door else 0xF3D9A0, wet=.5); c.draw(box(px+14, 516, pw-28, 160 if door else 196), 0xFBE6B4 if not door else 0xE9C88E, width=1.8); c.pen([[(px+pw/2,518),(px+pw/2,674)]], INK, 2.4)
            if not door:                                              # cakes in the window
                for j in range(3): cx = px+30+j*(pw-60)/2; c.draw(ellipse(cx, 700, 44, 12), 0xFFFFFF, width=1.4); c.draw([(cx-15,698),(cx-14,674,cx,672),(cx+14,674,cx+15,698),(cx-15,698)], [0xF4B7C2,0xC98A5A,0xFBF0DA][(i+j) % 3], width=1.4); c.wash(ellipse(cx,669,9), 0xD9414F, wob=0)
        top, mid = 350, 470; c.draw(poly((x+10,top),(x+w-10,top),(x+w+34,mid),(x-34,mid)), 0xFBEFE0); n = 12
        for i in range(0, n, 2): f = lambda t, a, b: a+(b-a)*t; c.wash(poly((f(i/n,x+10,x+w-10),top),(f((i+1)/n,x+10,x+w-10),top),(f((i+1)/n,x-34,x+w+34),mid),(f(i/n,x-34,x+w+34),mid)), 0xC98188, wet=.5, alpha=.85)
        for i in range(n): a, b = x-34+(w+68)*i/n, x-34+(w+68)*(i+1)/n; c.draw([(a,mid),(b,mid),(b,mid+44,(a+b)/2,mid+48),(a,mid+44,a,mid)], 0xC98188 if i % 2 == 0 else 0xFBEFE0, width=1.8)
        c.draw(box(x+w/2-210, 292, 420, 60, 8), 0xFFF8E8)
        import cairo
        got = c._mask(np.array([(x+w/2-220,290),(x+w/2+220,360)]), 0, lambda k: (k.select_font_face('serif', cairo.FONT_SLANT_ITALIC, cairo.FONT_WEIGHT_NORMAL), k.set_font_size(46), k.move_to(x+w/2-k.text_extents(name).width/2, 338), k.show_text(name)))
        c._lay(rgb(0xA8505C), None, got[0]*.9, got[1])
    # The arcade in front of it.
    for x in (-60, 960, 1940): c.draw(box(x, 210, 110, 640), 0xE9C79A, wet=.6); c.draw(box(x-24, 200, 158, 36, 6), 0xF3DDB8); c.draw(box(x-16, 790, 142, 50, 6), 0xD9B283); c.pen([[(x+24,250),(x+22,780)],[(x+84,250),(x+88,780)]], INK, 2, alpha=.5)
    for x0, x1 in ((50,960),(1070,1940)):
        m = (x0+x1)/2; c.pen([[(x0-40,206),(x0+60,-150,m,-160),(x1-60,-150,x1+40,206)]], 0xE9C79A, 60, .15, .95, (0,0)); c.pen([[(x0,206),(x0+90,-110,m,-124),(x1-90,-110,x1,206)],[(x0-72,206),(x0+20,-190,m,-196),(x1-20,-190,x1+72,206)]], INK, 4, .35, .9, (0,0))
    c.pen([[(1015,60),(1015,92)],[(1015,64),(1100,60)]], INK, 6); 
    c.draw(poly((988,98),(1042,98),(1034,176),(996,176)), 0xFBE3A4); c.draw(poly((980,98),(1015,70),(1050,98)), 0x3F4648); c.glow(1015, 136, 190, 190, 0xFFE09A, .5)
    boards(c, 830, 1333, 0xD9BFA6, n=9, cross=9); c.wash([(500,830),(700,900,650,1333),(0,1333),(0,1000),(200,850,500,830)], 0xC9A0A0, wet=.5, alpha=.35, wob=8); c.pen([[(0,832),(2000,832)]], INK, 4, .4, .9, (0,0), step=14)
    for x in (930, 1096): c.draw(poly((x-52,790),(x+52,790),(x+40,890),(x-40,890)), 0x8E9A98); bush(c, x, 806, 170, 150, DEEP, 170); [c.flower(x+c.rng.uniform(-60,60), c.rng.uniform(690,780), 12, 0xF4A9BA) for _ in range(5)]
    splash(c, 40)
@scene('Library')
def _(c):
    wall(c, 820, 0xEFE4D2)
    for x, w in ((20,470),(510,300),(1190,300),(1510,470)):
        c.draw(box(x, -20, w, 830), 0xF2E8D8, width=3); c.draw(box(x+22, 20, w-44, 560), 0x7B6E58, wet=.6); c.hatch(box(x+22,20,w-44,560), 0x4A4234, 12, 1.2, 2, .3)
        for i, y in enumerate((150, 300, 450, 590)): shelf_of_books(c, x+28, y-8, w-58, 122); c.draw(box(x+14, y-10, w-28, 18, 3), 0xF7F0E2, width=2)
        c.draw(box(x+18, 620, w-36, 170, 5), 0xE9DDC9, wet=.4); c.draw(box(x+40, 640, w-80, 130, 10), 0xE2D6C4, width=2); m = x+w/2; c.draw(ellipse(m, 705, 54, 92), 0xF6EEDC, width=2); c.pen([[(m,740),(m,672)],[(m,730),(m-18,716,m-16,700)],[(m,730),(m+18,716,m+16,700)],[(m,708),(m-13,696,m-11,684)],[(m,708),(m+13,696,m+11,684)]], 0xC9973A, 4, .3)
        c.draw([(m-60,-4),(m-30,-30,m,8),(m+30,-30,m+60,-4),(m,40,m-60,-4)], 0xF6EEDC, width=2)
    # A tall window with evening light, and a window seat.
    c.draw(box(822, -10, 356, 820), 0xF2E8D8, width=3); q = [(850,640),(850,180),(850,30,1000,24),(1150,30,1150,180),(1150,640),(850,640)]; c.draw(q, 0xCFE3EA, width=3)
    with c.clip(q): c.wash(box(840,300,330,350), 0xF7DDB8, fade=(640,300)); tree(c, 920, 640, 260, 420, SPRING+TEAL, 0x5A4A3C, 240, 10); tree(c, 1090, 650, 220, 330, TEAL, 0x5A4A3C, 180, 10)
    c.pen([[(1000,26),(1000,638)],[(850,190),(1150,190)],[(850,340),(1150,340)],[(850,490),(1150,490)]], 0xFBF5EA, 13, .15, 1, (0,0)); c.pen([[(1007,26),(1007,638)],[(850,197),(1150,197)],[(850,347),(1150,347)],[(850,497),(1150,497)]], INK, 2, .4)
    for k in (-1, 1): X = lambda x: 1000+k*(x-1000); c.draw([(X(1196),10),(X(1090),20),(X(1110),220,X(1166),420),(X(1150),540,X(1176),660),(X(1206),660),(X(1196),10)], 0x9DB49A, wet=.45); c.pen([[(X(1130),20),(X(1136),220,X(1180),420)],[(X(1170),14),(X(1168),240,X(1190),420)]], 0x5F7A5E, 2.6); c.pen([[(X(1150),424),(X(1204),414)]], 0xE2B65A, 11, .2)
    c.draw(box(836, 660, 328, 140, 6), 0xE2D6C4); c.draw(box(826, 638, 348, 40, 14), 0xC98188); c.draw(ellipse(890, 622, 84, 56, -.3), 0xE9C98A)
    # The ladder.
    c.pen([[(1236,-10),(1300,800)],[(1322,-10),(1398,800)]], INK, 17, .1, 1, (0,0)); c.pen([[(1236,-10),(1300,800)],[(1322,-10),(1398,800)]], 0xB07B50, 12, .2, 1, (0,0)); c.pen([[(1240+i*8,60+i*96),(1330+i*8.6,60+i*96)] for i in range(8)], INK, 14, .1, 1, (0,0)); c.pen([[(1240+i*8,60+i*96),(1330+i*8.6,60+i*96)] for i in range(8)], 0xC9966A, 9, .2, 1, (0,0))
    boards(c, 800, 1333, 0xB9C6CE, 0x6E7C86, 12, cross=6); c.pen([[(0,802),(2000,802)]], INK, 4, .4, .9, (0,0), step=14)
    q = poly((420,880),(1580,880),(1800,1333),(200,1333)); c.draw(q, 0xA85F62, wet=.4); c.draw(poly((470,900),(1530,900),(1730,1310),(270,1310)), 0xC98184, width=2.4); c.draw(poly((510,918),(1490,918),(1670,1290),(330,1290)), 0xB06A6C, width=2, wet=.4)
    for x, y in ((130,900),(1840,910)): c.draw(poly((x-60,y-10),(x+30,y-24),(x+52,y+22),(x-40,y+38)), 0x7F9A6E); c.draw(poly((x+30,y+30),(x+110,y+20),(x+120,y+50),(x+40,y+62)), 0x8A5A3E)
    splash(c, 30)
@scene('Hall')
def _(c):
    wall(c, 820, 0xF3DFC0); 
    for x in range(0, 2000, 125): c.draw(box(x+4, 560, 117, 240, 3), 0xC08A5C, wet=.4, width=2); c.draw(box(x+24, 586, 77, 186, 3), 0xCB996A, width=1.8, wet=.4)
    c.draw(box(-10, 540, 2020, 26, 3), 0xA9744C)
    for x in (70, 1650):
        q = [(x,500),(x,150),(x+8,20,x+140,14),(x+272,20,x+280,150),(x+280,500),(x,500)]; c.draw(q, 0xCDE6EE, width=3)
        with c.clip(q): c.glow(x+140, 120, 260, 220, 0xFFFFFF, .7); tree(c, x+90, 510, 250, 330, [0xF0B060,0xE58F54,0xD9744A,0xF3CB7E], 0x5A4A3C, 230, 10); tree(c, x+230, 510, 180, 240, SPRING, 0x5A4A3C, 130, 9)
        c.pen([[(x+140,16),(x+140,498)],[(x+2,170),(x+278,170)],[(x+2,330),(x+278,330)]], 0xFBF5EA, 11, .15, 1, (0,0)); c.pen([[(x+146,16),(x+146,498)],[(x+2,176),(x+278,176)],[(x+2,336),(x+278,336)]], INK, 2); c.draw(box(x-20, 498, 320, 24, 4), 0xFBF5EA)
    c.draw(box(430, 90, 1140, 430, 8), 0xA9744C, width=3); c.draw(box(456, 114, 1088, 382, 4), 0x55756A, wet=.5); c.glow(900, 300, 900, 260, 0x8FA89E, .35); chalk = 0xF7F3E6
    c.pen([[(520,190),(640,150,760,190)],[(520,190),(520,330)],[(760,190),(760,330)],[(520,330),(640,300,760,330)],[(640,172),(640,316)]]+[[(540,y),(620,y-10)] for y in (222,250,278)]+[[(660,y-10),(740,y)] for y in (222,250,278)], chalk, 5, .6, .85)
    for x, y, r in ((1000,300,96),(1000,300,60),(1000,300,18)): c.pen([ellipse(x,y,r*2)], chalk, 4, .6, .8, (0,0))
    c.pen([[(904,300),(1096,300)],[(1000,204),(1000,396)]], chalk, 3, .65, .7); c.pen([[(1220,370),(1300,180),(1390,370),(1220,370)],[(1300,182),(1300,370)]], chalk, 5, .6, .85); c.pen([[(1420,200),(1450,170,1470,200),(1480,240,1440,270)],[(1440,300),(1441,303)]], chalk, 5, .5, .85); c.pen([[(560,420+i*22),(560+c.rng.uniform(300,760),418+i*22)] for i in range(3)], chalk, 3.4, .7, .6)
    c.flower(860, 170, 26, 0xF4C0CA); c.draw(box(456, 496, 1088, 18, 4), 0xCB996A); c.pen([[(600+i*90,494),(640+i*90,494)] for i in range(5)], 0xF7F3E6, 9, .2, 1)
    c.draw(ellipse(1000, 44, 96, 96), 0xFBF5EA, width=4); c.pen([[(1000,44),(1000,14)],[(1000,44),(1024,56)]], INK, 5, .2); 
    for x in (350, 1610): c.pen([[(x,0),(x,70)]], INK, 4); c.draw([(x-42,116),(x-40,70,x,68),(x+40,70,x+42,116),(x-42,116)], 0x7D9C8A); c.glow(x, 150, 200, 170, 0xFFE09A, .5)
    boards(c, 800, 1333, 0xD0A67A, n=14); c.pen([[(0,802),(2000,802)]], INK, 4, .4, .9, (0,0), step=14); splash(c, 30)
@scene('Bedroom')
def _(c):
    P = 0xF3D8CC; wall(c, 790, P, .56, wet=.35)
    for y in range(60, 620, 112):                                  # small sprigs, like printed paper
        for x in range(60+(y//112 % 2)*80, 2000, 160): c.pen([[(x,y+14),(x+2,y,x,y-14)],[(x,y+4),(x-10,y-2,x-12,y-10)],[(x,y+2),(x+10,y-4,x+12,y-12)]], P, 2.6, .55, .6, dye=.34); c.wash(ellipse(x,y-18,11), P, .85, wob=.4)
    c.draw(box(-10, 620, 2020, 176), 0xFBF3E4, width=2.4)
    for x in range(-60, 2000, 170): c.draw(box(x+14, 652, 142, 116, 4), 0xF6EAD6, width=1.8)
    c.draw(box(-10, 604, 2020, 26, 4), 0xE9CFA8); c.draw(box(-10, 786, 2020, 24, 3), 0xE9CFA8); c.draw(box(-10, -12, 2020, 42), 0xD9B283, width=2.4)
    c.pen([[(0,60),(330,170,690,64)],[(1310,64),(1680,176,2000,58)]], 0x8A6A50, 3, .3, .9, (0,0), step=12)
    for x0, x1, dip in ((0,690,104),(1310,2000,110)):
        for i in range(1,8): t = i/8; x = x0+(x1-x0)*t; y = 62+dip*4*t*(1-t)*.5; col = [0xF4B7C2,0xF6D58E,0xAFCFB4,0xB5CDE4][i % 4]; c.draw(poly((x-22,y),(x+22,y),(x,y+44)), col, width=1.8)
    boards(c, 800, 1333, 0xE0BC90, n=13, cross=7); splash(c, 24)
def window(c, sky, light, far, night=False, rain=False):
    """My Room’s window, with one kind of weather in it."""
    r = c.rng; q = box(34, 40, 492, 396, 6); c.wash(q, sky, wet=.45, wob=0)
    with c.clip(q):
        c.wash(box(30,180,500,270), light, fade=(436,170), wob=0)
        if night:
            c.draw(ellipse(410, 120, 78, 78), 0xFBE9B4, width=0.1); c.glow(410, 120, 200, 200, 0xFBE9B4, .4)
            for _ in range(34): x, y = r.uniform(40,520), r.uniform(46,270); c.wash(poly(*around(x, y, r.uniform(3,7), 8, .35)), 0xFFF6D6, wob=0)
        elif not rain:
            for x, y in ((130,110),(360,90)): [c.wash(ellipse(x+d,y+abs(d)*.2,86,44), 0xFFFFFF, wet=.1, wob=3, alpha=.85) for d in (-44,0,44)]
        c.wash([(30,330),(150,260,280,320),(400,250,530,310),(530,440),(30,440),(30,330)], far[0], wet=.5, wob=5); 
        for x, w, h, col in ((120,60,70,0),(220,70,92,1),(330,56,66,2),(430,72,84,0)): c.draw(box(x, 400-h, w, h+40), [0xF3E2C8,0xE9CDB4,0xE6D9CC][col] if not night else [0x6B6C92,0x5C5F86,0x74739A][col], width=1.6); c.draw(poly((x-10,402-h),(x+w/2,370-h),(x+w+10,402-h)), 0xB5705E if not night else 0x4B4568, width=1.6); [c.wash(box(x+12+i*24,418-h,12,16), 0xFFDF8E if night or rain else 0x9DB8C6, wob=0) for i in range(2)]
        tree(c, 66, 446, 170, 230, far[1], 0x5A4A3C, 150, 9); tree(c, 500, 446, 150, 200, far[1], 0x5A4A3C, 130, 9)
        if rain: c.pen([[(x,y),(x-9,y+34)] for x, y in zip(r.uniform(40,540,90), r.uniform(30,420,90))], 0xFFFFFF, 2.4, .3, .7)
    c.outline(q, INK, 3); F = 0xFBF5EA
    for b in (box(18,24,524,24,4),box(18,24,24,424,4),box(518,24,24,424,4),box(268,40,24,396,2),box(34,222,492,20,2)): c.draw(b, F, width=2.2)
    c.draw(box(0, 434, 560, 34, 6), 0xE9CFA8, width=2.4); c.pen([[(-6,14),(566,14)]], 0xB98253, 13, .2, 1, (0,0))
    for k in (-1, 1):
        X = lambda x: 280+k*(x-280); q = [(X(566),14),(X(440),14),(X(446),180,X(520),300),(X(516),380,X(530),440),(X(572),440),(X(566),14)]; c.draw(q, 0xFFF6E8, wet=.12); c.pen([[(X(476),18),(X(484),190,X(536),300)],[(X(520),18),(X(526),200,X(552),300)]], 0xCDB6A0, 2.2, alpha=.7); c.pen([[(X(512),304),(X(570),296)]], 0xE58AA0, 11, .2, 1)
        for y in range(40,430,54): c.flower(X(556), y, 9, 0xF4B7C2)
@scene('window-day', 560, 470, 1.5)
def _(c): window(c, 0xB9DCEC, 0xFDF3DC, (0xA9C79A, SPRING))
@scene('window-dusk', 560, 470, 1.5)
def _(c): window(c, 0xF2B49A, 0xFBE0A0, (0xB58FA6, [0xC98A6A,0xB5705E,0xE0A86A,0x9A6A70]))
@scene('window-night', 560, 470, 1.5)
def _(c): window(c, 0x4A5388, 0x7F7FB0, (0x3F4A70, [0x46608A,0x3B4F74,0x58729A]), True)
@scene('window-rain', 560, 470, 1.5)
def _(c): window(c, 0xA3B4BF, 0xD5DEDF, (0x8AA39C, DEEP), rain=True)

def draw(name):
    f, w, h, s = SCENES[name]; c = Canvas(w, h, s, back=None if name.startswith('window') else PAPER); f(c); solid = not name.startswith('window'); c.save('Scenes/'+name, solid=solid)
    if solid:                                                    # A whole picture is much smaller as a JPEG.
        p = ART/'Scenes'/(name+'.png'); Image.open(p).save(p.with_suffix('.jpg'), quality=90, subsampling=0); p.unlink()
    return name
if __name__ == '__main__':
    import scenes; import town; SCENES.update(scenes.SCENES)
    want = [n for n in SCENES if not sys.argv[1:] or any(n.startswith(a) for a in sys.argv[1:])]
    with Pool() as pool: print(*pool.map(draw, want, 1))
