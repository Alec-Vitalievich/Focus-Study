"""The town map. Every door is where a street ends, so keep these the same as TownMap.town in App/World.swift."""
from scenes import *
Q = lambda x, y: (x*2000, y*2000)
STREETS = [((.50,.58),(.64,.74)),((.64,.74),(.50,.92)),((.50,.92),(.36,.74)),((.36,.74),(.50,.58)),((.50,.58),(.38,.50)),((.38,.50),(.25,.46)),((.50,.58),(.62,.50)),((.62,.50),(.75,.46)),
           ((.21,.86),(.36,.868)),((.36,.868),(.50,.92)),((.36,.868),(.36,.74)),((.79,.86),(.64,.868)),((.64,.868),(.50,.92)),((.64,.868),(.64,.74)),((.50,.92),(.50,1.30)),((.50,1.30),(.25,1.30)),((.50,1.30),(.76,1.30)),((.50,.58),(.50,.30)),((.50,1.30),(.50,1.44))]
def roof(c, x, y, w, h, color, over=30, tiles=True):
    q = [(x-w/2-over,y),(x-w/2+w*.12,y-h),(x+w/2-w*.12,y-h),(x+w/2+over,y),(x,y+14,x-w/2-over,y)]; c.draw(q, color, width=3.4, wet=.4)
    if tiles:
        with c.clip(q): c.pen([[(t,yy),(t+15,yy+15,t+30,yy)] for i, yy in enumerate(np.arange(y-h+14,y+6,24)) for t in np.arange(x-w/2-over+(i % 2)*15,x+w/2+over,30)], INK, 2, .5, .55)
def windowpane(c, x, y, w, h, lit=0xFBE3A4, box_=True):
    c.draw(box(x-w/2,y,w,h,4), lit, width=2.6); c.pen([[(x,y),(x,y+h)],[(x-w/2,y+h*.45),(x+w/2,y+h*.45)]], INK, 2.4)
    if box_: c.draw(box(x-w/2-8,y+h,w+16,14,3), WOOD, width=2); bush(c, x, y+h+6, w+18, 26, DEEP, 30, 6); [c.flower(x+d*w*.36, y+h-6, 9, 0xF4A9BA) for d in (-1,0,1)]
def door(c, x, y, w, h, color, arch=True):
    q = [(x-w/2,y),(x-w/2,y-h*.7),(x-w/2,y-h,x,y-h),(x+w/2,y-h,x+w/2,y-h*.7),(x+w/2,y),(x-w/2,y)] if arch else poly((x-w/2,y),(x-w/2,y-h),(x+w/2,y-h),(x+w/2,y)); c.draw(q, color, width=3); c.wash(ellipse(x+w*.28,y-h*.42,11), 0xF1C35B, wob=0); c.pen([[(x,y-4),(x,y-h+6)]], INK, 1.8, alpha=.5)
    c.draw(box(x-w*.75, y-4, w*1.5, 18, 4), 0xD9CBB4, width=2.2)
@scene('Town', 2000, 3000)
def _(c):
    c.wash(box(0,0,2000,3000), 0xC3D69B, wet=.6, edge=0, wob=0); c.wash([(-60,-60),(2060,-60),(2060,330),(1500,420,1000,330),(500,240,-60,370),(-60,-60)], 0xCDE6EE, wet=.4, wob=6); 
    for q, col in (([(0,330),(300,130,620,300),(900,130,1240,300),(1600,120,2000,310),(2000,470),(0,470),(0,330)], 0xA9C9B4), ([(0,400),(400,270,900,400),(1400,280,2000,390),(2000,540),(0,540),(0,400)], 0xB5CF94)): c.wash(q, col, wet=.5, wob=5); c.pen([q[:4]], 0x6E8F6A, 2.2, .6, .6)
    for x, y in ((330,120),(1540,90),(940,70)): [c.wash(ellipse(x+d,y+abs(d)*.2,190,80), 0xFFFFFF, wet=.1, wob=4, alpha=.8) for d in (-100,0,110)]
    r = c.rng
    for _ in range(120): x, y = r.uniform(0,2000), r.uniform(520,3000); c.pen([[(x-9,y),(x-12,y-16)],[(x,y),(x,y-20)],[(x+9,y),(x+12,y-16)]], 0x7F9A5C, 2.2, .5, .6)
    for _ in range(70):
        x, y = r.uniform(30,1970), r.uniform(1000,2960)
        if min(np.hypot(*(np.array((x,y))-(np.array(a)+(np.array(b)-a)*np.clip(np.dot(np.array((x,y))-a,np.array(b)-a)/np.dot(np.array(b)-a,np.array(b)-a),0,1)))) for a, b in [[Q(*a),Q(*b)] for a, b in STREETS]) > 120 and np.hypot(x-1000,y-1490) > 440 and not 1930 < y < 2220: c.flower(x, y, r.uniform(9,14), int(r.choice([0xFFFBF0,0xF4A9BA,0xF6D58E,0xBBA3DB])))
    # A stream with a bridge.
    river = [(0,2090),(300,1960,560,2060),(860,2170,1000,2060),(1300,1900,1600,2060),(1800,2130,2000,2040)]
    for w, col in ((128,0x7FA9B4),(112,0xA9D8E4)): c.pen([river], col, w, .1, 1, (0,0), 0)
    c.pen([shift(river, r.uniform(-20,20), d) for d in (-26,-4,20)], 0xFFFFFF, 4, .6, .6, step=16)
    # Streets of pale stone.
    S = [[Q(*a),Q(*b)] for a, b in STREETS]
    c.pen(S, 0xA98F70, 142, .1, 1, (0,0), .8, step=14); c.pen(S, 0xF1E0C2, 128, .1, 1, (0,0), .8, step=14)
    ring = ellipse(1000,1490,760,820); c.wash(ring, 0xF1E0C2, wet=.35, edge=.1); c.outline(ring, 0xA98F70, 4); c.wash(ellipse(1000,1490,660,720), 0xE6CFA9, wet=.4)
    for a, b in STREETS:
        a, b = np.array(Q(*a)), np.array(Q(*b)); L = np.hypot(*(b-a)); d = (b-a)/L; n = np.array((-d[1],d[0]))
        for t in np.arange(20, L-10, 34): o = r.uniform(-46,46); p = a+d*t+n*o; c.wash(ellipse(p[0],p[1],r.uniform(26,42),r.uniform(16,24)), int(r.choice([0xDCC5A0,0xE9D6B4,0xD3B992])), edge=.35, wob=1, alpha=.8)
    for a in np.linspace(0,6.28,40)[:-1]:
        for q_ in (.62,.86): c.wash(ellipse(1000+np.cos(a)*q_*330,1490+np.sin(a)*q_*360,44,28,a), [0xDCC5A0,0xE9D6B4,0xD3B992][int(a*7) % 3], edge=.35, alpha=.7)
    # The bridge.
    c.draw(box(896,1956,208,230,8), 0xC79A6C, width=3); c.pen([[(900,y),(1100,y)] for y in range(1976,2186,22)], INK, 2.2, alpha=.55)
    for x in (886, 1114): c.pen([[(x,1950),(x,2190)]], INK, 20, .1, 1, (0,0)); c.pen([[(x,1950),(x,2190)]], 0xA9744C, 14, .1, 1, (0,0)); [c.draw(ellipse(x,y,28,28), 0xD9A979, width=2.4) for y in (1954,2070,2186)]
    # The fountain.
    c.draw(ellipse(1000,1520,330,170), 0xD6CDBE, width=3.4); c.draw(ellipse(1000,1504,290,136), 0xA9D8E4, width=2.8); c.draw([(976,1500),(984,1430,976,1400),(1024,1400),(1016,1430,1024,1500),(976,1500)], 0xD6CDBE); c.draw(ellipse(1000,1398,150,44), 0xD6CDBE, width=3); c.wash(ellipse(1000,1394,124,28), 0xA9D8E4)
    c.pen([[(1000,1396),(1000+k*30,1310,1000+k*w,1500)] for k in (-1,1) for w in (60,96,124)]+[[(1000,1396),(1000,1330)]], 0xFFFFFF, 6, .45, .9); [c.wash(ellipse(1000+r.uniform(-110,110),1500+r.uniform(-34,34),r.uniform(10,26),7), 0xFFFFFF, wob=0, alpha=.7) for _ in range(20)]
    # Library, top left.
    x, y = 500, 880; c.draw(box(x-300,y-330,600,330), 0xF2E6D2, width=3.4, wet=.35); c.draw(poly((x-340,y-330),(x+340,y-330),(x,y-520)), 0xE6D2B4, width=3.4); c.draw(poly((x-250,y-346),(x+250,y-346),(x,y-486)), 0xF2E6D2, width=2.4); c.draw(ellipse(x,y-400,80,80), 0xCFE3EA, width=3); 
    for d in (-1, 1): c.pen([[(x,y-396),(x+d*32,y-414,x+d*30,y-384)]], INK, 2)
    for dx in (-250,-130,130,250): c.draw(box(x+dx-18,y-300,36,290,8), 0xFBF5EA, width=2.8); c.draw(box(x+dx-26,y-312,52,18,4), 0xE6D2B4, width=2.4); c.draw(box(x+dx-26,y-18,52,18,4), 0xE6D2B4, width=2.4)
    for dx in (-190,190): windowpane(c, x+dx, y-240, 66, 110, box_=False); books(c, x+dx-30, y-132, 60, 40, SPINES)
    door(c, x, y, 120, 210, 0x7F9A80); c.draw(box(x-330,y-344,660,20,4), 0xD9C09A, width=2.8)
    # Lecture hall, top right, with a clock tower.
    x, y = 1500, 880; c.draw(box(x-300,y-290,600,290), 0xE3A98C, width=3.4, wet=.4); c.hatch(box(x-300,y-290,600,290), 0x9A5C48, 18, 0, 2, .4); roof(c, x, y-280, 600, 120, 0x6F8794)
    c.draw(box(x-86,y-520,172,520), 0xEBB79A, width=3.4, wet=.4); c.draw(poly((x-116,y-516),(x+116,y-516),(x,y-690)), 0x6F8794, width=3.4); c.draw(ellipse(x,y-430,116,116), 0xFFFBF0, width=3.4); c.pen([[(x,y-430),(x,y-470)],[(x,y-430),(x+26,y-418)]], INK, 5, .2, 1); c.pen([[(x,y-690),(x,y-740)]], INK, 4); c.draw(poly((x,y-740),(x+54,y-724),(x,y-706)), 0xF1C35B, width=2.2)
    for dx in (-230,-140,140,230): windowpane(c, x+dx, y-230, 60, 120)
    door(c, x, y, 110, 180, 0x8A5A3E)
    # Café, on the left.
    x, y = 420, 1680; c.draw(box(x-260,y-430,520,430), 0xF6E0BC, width=3.4, wet=.4); roof(c, x, y-420, 520, 120, 0x8FA9B5); [windowpane(c, x+dx, y-380, 76, 100) for dx in (-160,0,160)]
    for dx in (-160,160): windowpane(c, x+dx, y-180, 130, 130, box_=False)
    door(c, x, y, 104, 180, 0x9A5C5A); n = 10
    for i in range(n): a, b = x-290+580*i/n, x-290+580*(i+1)/n; A, B = x-250+500*i/n, x-250+500*(i+1)/n; col = 0xD98A94 if i % 2 == 0 else 0xFFF6EA; c.draw([(A,y-250),(B,y-250),(b,y-196),((a+b)/2,y-166,a,y-196),(A,y-250)], col, width=2.4)
    for dx in (-330,): c.draw(ellipse(x+dx+50,y+20,130,44), 0xFFF6EA, width=2.6); c.pen([[(x+dx+50,y+40),(x+dx+50,y+96)]], INK, 7); c.draw(box(x+dx+30,y-14,26,26,5), 0xF6BCC8, width=2)
    # Tea room, on the right.
    x, y = 1580, 1680; c.draw(box(x-250,y-250,500,250), 0xF7EBD2, width=3.4, wet=.3); c.draw(box(x-262,y-26,524,30,3), DARKWOOD, width=2.8)
    for dx in (-170,170): c.draw(box(x+dx-66,y-210,132,176,3), 0xFFF9EC, width=3); c.pen([[(x+dx-66+44*i,y-210),(x+dx-66+44*i,y-34)] for i in (1,2)]+[[(x+dx-66,y-210+44*i),(x+dx+66,y-210+44*i)] for i in (1,2,3)], DARKWOOD, 3.4)
    for yy, w, h in ((y-240,560,110),(y-400,380,100)):
        if w < 500: c.draw(box(x-150,y-400,300,70), 0xF7EBD2, width=3); [c.draw(box(x+d-26,y-392,52,46,3), 0xFBE3A4, width=2.2) for d in (-90,0,90)]
        q = [(x-w/2-50,yy+8),(x-w/2+20,yy-20,x-w/2+80,yy-h),(x+w/2-80,yy-h),(x+w/2-20,yy-20,x+w/2+50,yy+8),(x,yy-14,x-w/2-50,yy+8)]; c.draw(q, 0x5B7F86, width=3.4, wet=.5); c.pen([[(x+t*(w/2-80),yy-h+4),(x+t*(w/2+20),yy-6)] for t in np.linspace(-1,1,15)], INK, 2.2, .5, .6)
    c.draw(poly((x-60,y-216),(x+60,y-216),(x+60,y-120),(x+4,y-124),(x,y-190),(x-4,y-124),(x-60,y-120)), 0x5E6FA0, width=2.8); c.flower(x-30, y-166, 15, 0xFFF6E6); c.flower(x+30, y-166, 15, 0xFFF6E6); c.draw(box(x-52,y-118,104,118), 0x4A3A36, width=2)
    for d in (-1, 1): c.pen([[(x+d*96,y-250),(x+d*96,y-214)]], INK, 3); c.draw(ellipse(x+d*96,y-184,50,64), 0xE2625C, width=2.8); c.pen([[(x+d*96-24,y-184+k),(x+d*96+24,y-184+k)] for k in (-14,0,14)], 0x9A3A38, 2); c.glow(x+d*96,y-184,120,120,0xFFD08A,.4)
    # Home, bottom left.
    x, y = 500, 2560; c.draw(box(x-210,y-250,420,250,6), 0xFBEBD0, width=3.4, wet=.3); c.draw(box(x+90,y-470,60,130), 0xC98463, width=3); roof(c, x, y-236, 420, 200, 0xE58A8E, 46); [windowpane(c, x+d, y-190, 84, 92) for d in (-130,130)]; door(c, x, y, 96, 170, 0x7FA9A0)
    c.draw([(x-46,y-300),(x-46,y-376,x,y-380),(x+46,y-376,x+46,y-300),(x-46,y-300)], 0xFBE3A4, width=3); c.pen([[(x,y-376),(x,y-302)]], INK, 2.4); c.draw(ellipse(x+120,y-520,60,40), 0xFFFFFF, width=.1); c.draw(ellipse(x+150,y-566,80,52), 0xFFFFFF, width=.1)
    for i in range(7):
        for d in (-1,): px = x+d*(110+i*30); c.draw([(px-9,y+66),(px-9,y+14),(px,y+2),(px+9,y+14),(px+9,y+66),(px-9,y+66)], 0xFFFBF0, width=2)
    # The shop, bottom right.
    x, y = 1520, 2560; c.draw(box(x-220,y-270,440,270,6), 0xCFE0D2, width=3.4, wet=.35); roof(c, x, y-256, 440, 140, 0xE9B45E, 40); c.draw(box(x-150,y-352,300,70,10), 0xFFFBF0, width=3)
    import cairo
    got = c._mask(np.array([(x-150,y-352),(x+150,y-280)]), 0, lambda k: (k.select_font_face('serif', cairo.FONT_SLANT_ITALIC, cairo.FONT_WEIGHT_BOLD), k.set_font_size(54), k.move_to(x-k.text_extents('Shop').width/2-4, y-300), k.show_text('Shop'))); c._lay(rgb(0xB5505E), None, got[0]*.95, got[1])
    windowpane(c, x-128, y-190, 140, 130, box_=False); windowpane(c, x+128, y-190, 140, 130, box_=False); door(c, x, y, 96, 180, 0xC98188); [c.draw(ellipse(x-165+i*36,y-72,28,30), [0xF4B7C2,0x9DB8D2,0xF1C35B][i], width=2) for i in range(3)]; [c.draw(box(x+92+i*36,y-90,26,30,3), [0xB9D1B0,0xE27A72,0xBBA3DB][i], width=2) for i in range(3)]
    # The lookout at the end of the north path.
    x, y = 1000, 560; [c.draw(box(x+d-10,y-190,20,190,4), 0xFFFBF0, width=2.6) for d in (-130,-60,60,130)]; c.draw([(x-190,y-180),(x-90,y-210,x,y-310),(x+90,y-210,x+190,y-180),(x,y-150,x-190,y-180)], 0xB9A3D2, width=3.2, wet=.4); c.draw(ellipse(x,y-314,24,24), 0xF1C35B, width=2.2); c.draw(ellipse(x,y,330,50), 0xE9D9C0, width=2.8)
    for _ in range(9): c.flower(x+r.uniform(-170,170), y-176+r.uniform(-10,22), 13, 0xF6BCC8)
    # Trees, bushes, flowers and lamps.
    for x, y, w, h, col in ((90,1020,260,330,DEEP),(960,880,1,1,None),(1900,1040,260,340,DEEP),(120,2010,250,320,BLOSSOM),(790,2000,1,1,None),(1890,2010,270,340,BLOSSOM),(130,2900,300,380,SPRING),(1860,2900,300,380,SPRING),(820,2560,1,1,None),(760,1150,190,240,BLOSSOM),(1240,1150,190,240,BLOSSOM),(150,620,200,250,TEAL),(1880,560,220,260,TEAL),(760,2880,230,280,DEEP),(1260,2880,230,280,DEEP),(1200,2360,1,1,None)):
        if col: tree(c, x, y, w, h, col, n=260, size=15)
    for x, y, w, h in ((180,900,170,80),(840,860,150,70),(1160,860,150,70),(1850,900,170,80),(140,1720,150,80),(700,1650,140,70),(1300,1650,140,70),(1870,1720,160,80),(260,2580,130,70),(760,2560,130,70),(1290,2560,120,60),(1770,2580,150,70),(860,2320,130,64),(1160,2440,140,66)):
        bush(c, x, y, w, h, DEEP, 90, 11); [c.flower(x+r.uniform(-w*.4,w*.4), y-r.uniform(h*.2,h*.9), 12, int(r.choice([0xF4A9BA,0xFBE3E6,0xF6D58E,0xBBA3DB]))) for _ in range(5)]
    for x, y in ((770,1270),(1230,1270),(760,1850),(1240,1850),(850,2470),(1150,2720)): c.pen([[(x,y),(x,y-190)]], INK, 13, .1, 1, (0,0)); c.pen([[(x,y),(x,y-190)]], 0x5B7F70, 8, .1, 1, (0,0)); c.glow(x,y-216,150,150,0xFFE09A,.55); c.draw(poly((x-26,y-240),(x+26,y-240),(x+18,y-190),(x-18,y-190)), 0xFBE3A4, width=2.6); c.draw(poly((x-34,y-240),(x,y-268),(x+34,y-240)), 0x5B7F70, width=2.6)
