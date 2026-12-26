#!/usr/bin/env python3
"""Draws Artwork/Seasons.png, the shop items added in 1.6.0. Needs numpy, pillow and pycairo.

Each item is painted in a 480 point square from simple outlines. Light comes from the upper left,
as in the other artwork. Run it again after changing a drawing."""
from multiprocessing import Pool
from math import cos, pi, sin
from pathlib import Path
import random
import re
import cairo
import numpy as np
from PIL import Image, ImageFilter

S = 2          # Drawn at twice the size, then reduced.
N = 480 * S
INK = 0x96583C
rng = np.random.default_rng(4)
GRAIN = np.asarray(Image.fromarray((rng.random((N // 3, N // 3)) * 255).astype('uint8')).resize((N, N), Image.BICUBIC), 'float32') / 255 - 0.5


def rgb(v): return np.array([v >> 16 & 255, v >> 8 & 255, v & 255], 'float32') / 255


def ellipse(x, y, w, h=None, turn=0):
    return ('e', x, y, w / 2, (h or w) / 2, turn)


def box(x, y, w, h, r):
    return ('b', x, y, w, h, r)


class Item:
    def __init__(self):
        self.pix = np.zeros((N, N, 4), 'float32')
        self.move = [(1, 0, 0, 1, 0, 0)]

    def at(self, x, y, scale=1, turn=0):
        item = self

        class Place:
            def __enter__(self):
                m = cairo.Matrix(*item.move[-1])
                m.translate(x, y)
                m.rotate(turn * pi / 180)
                m.scale(scale, scale) if isinstance(scale, (int, float)) else m.scale(*scale)
                item.move.append(tuple(m))

            def __exit__(self, *_): item.move.pop()
        return Place()

    def mask(self, shape, width=None):
        surface = cairo.ImageSurface(cairo.FORMAT_A8, N, N)
        c = cairo.Context(surface)
        c.scale(S, S)
        c.transform(cairo.Matrix(*self.move[-1]))
        c.set_line_cap(cairo.LINE_CAP_ROUND)
        c.set_line_join(cairo.LINE_JOIN_ROUND)
        for part in shape if isinstance(shape, list) else [shape]:
            if part[0] == 'e' and not isinstance(part, str):
                _, x, y, w, h, turn = part
                c.save(); c.translate(x, y); c.rotate(turn * pi / 180); c.scale(w, h)
                c.new_sub_path(); c.arc(0, 0, 1, 0, 2 * pi); c.close_path(); c.restore()
            elif part[0] == 'b' and not isinstance(part, str):
                _, x, y, w, h, r = part
                c.new_sub_path()
                for cx, cy, a in ((x + w - r, y + r, -90), (x + w - r, y + h - r, 0), (x + r, y + h - r, 90), (x + r, y + r, 180)):
                    c.arc(cx, cy, r, a * pi / 180, (a + 90) * pi / 180)
                c.close_path()
            else:
                for op, args in re.findall(r'([MLQCZ])([^MLQCZ]*)', part):
                    v = [float(n) for n in re.findall(r'-?[\d.]+', args)]
                    if op == 'Z': c.close_path()
                    elif op == 'M': c.move_to(*v)
                    elif op == 'L':
                        for i in range(0, len(v), 2): c.line_to(v[i], v[i + 1])
                    elif op == 'C':
                        for i in range(0, len(v), 6): c.curve_to(*v[i:i + 6])
                    else:
                        for i in range(0, len(v), 4):
                            (a, b), (p, q, x, y) = c.get_current_point(), v[i:i + 4]
                            c.curve_to(a + (p - a) * 2 / 3, b + (q - b) * 2 / 3, x + (p - x) * 2 / 3, y + (q - y) * 2 / 3, x, y)
        if width:
            c.set_line_width(width)
            c.stroke()
        else: c.fill()
        surface.flush()
        return np.ndarray((N, surface.get_stride()), 'uint8', surface.get_data())[:, :N].astype('float32') / 255

    def lay(self, colour, alpha):
        a = alpha[..., None]
        old = self.pix[..., 3:]
        total = a + old * (1 - a)
        self.pix[..., :3] = np.where(total > 0, (colour * a + self.pix[..., :3] * old * (1 - a)) / np.maximum(total, 1e-6), 0)
        self.pix[..., 3:] = total

    def paint(self, shape, colour, soft=16, line=4.5, ink=INK, opacity=1, shade=0.42, shine=0.5, clip=None):
        m = self.mask(shape)
        if clip is not None: m = m * clip
        body = rgb(colour)[None, None] * np.ones((N, N, 1), 'float32')
        if soft:
            b = np.asarray(Image.fromarray((m * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(soft * S)), 'float32') / 255
            d = int(soft * S * 0.6)
            dark = np.clip(1.05 - np.roll(b, (-d, -d), (0, 1)) * 1.1, 0, 1)[..., None]
            light = np.clip(1.05 - np.roll(b, (d, d), (0, 1)) * 1.1, 0, 1)[..., None]
            deep = rgb(colour) ** 1.7 * np.array([0.92, 0.72, 0.74], 'float32')
            body = body * (1 - dark * shade) + deep * dark * shade
            body = body * (1 - light * shine) + np.array([1, 0.98, 0.9], 'float32') * light * shine
        body = np.clip(body + GRAIN[..., None] * 0.035, 0, 1)
        self.lay(body, m * opacity)
        if line: self.line(shape, ink, line, clip=clip)
        return m

    def line(self, shape, colour=INK, width=4.5, opacity=1, clip=None):
        m = self.mask(shape, width) * opacity
        self.lay(rgb(colour), m if clip is None else m * clip)

    def glow(self, x, y, size, colour, opacity):
        m = self.mask(ellipse(x, y, size))
        b = np.asarray(Image.fromarray((m * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(size * S / 7)), 'float32') / 255
        self.lay(rgb(colour), b * opacity)

    # Small pieces that several items share.
    def blossom(self, x, y, size, colour=0xFFC0CE, turn=0, line=2.2):
        with self.at(x, y, size / 40, turn):
            for i in range(5):
                with self.at(0, 0, 1, i * 72):
                    self.paint('M 0 2 C -14 -4 -15 -20 -4 -21 L 0 -17 L 4 -21 C 15 -20 14 -4 0 2 Z', colour, 4, line * 40 / size, 0xC4606C)
                    self.line('M 0 -3 L 0 -10', 0xE8738A, 1.6, 0.6)
            self.paint(ellipse(0, 0, 9), 0xFFD25C, 2, 1.3, 0xC07A34)

    def leaf(self, x, y, size, turn, colour=0x8DBB4E):
        with self.at(x, y, size / 40, turn):
            self.paint('M 0 0 C -16 -10 -14 -32 0 -42 C 14 -32 16 -10 0 0 Z', colour, 6, 2.6 * 40 / size, 0x55702F)
            self.line('M 0 -3 L 0 -32', 0x5F8236, 1.8, 0.7)

    def smile(self, x, y, size, ink=0x6B3B2C):
        with self.at(x, y, size / 100):
            for side in (-1, 1):
                self.line(f'M {side * 34 - 11} 0 Q {side * 34} -13 {side * 34 + 11} 0', ink, 5)
                self.lay(rgb(0xFF8F92), self.mask(ellipse(side * 50, 17, 24, 13)) * 0.55)
            self.line('M -9 11 Q -4 18 0 11 Q 4 18 9 11', ink, 4)

    def cell(self): return Image.fromarray((np.clip(self.pix, 0, 1) * 255).astype('uint8')).resize((480, 480), Image.LANCZOS)


def tulips():
    i = Item()
    for x, y, top, lean in ((150, 300, 126, -20), (335, 300, 134, 20), (240, 300, 78, 0)):
        i.line(f'M 240 330 Q {x + lean} 250 {x} {top + 40}', 0x5F8A3C, 13); i.line(f'M 240 330 Q {x + lean} 250 {x} {top + 40}', 0x96C25A, 7)
    for x, y, s, t in ((205, 330, 150, -46), (275, 330, 150, 46), (222, 335, 128, -14), (262, 335, 122, 16)): i.leaf(x, y, s, t, 0x93C060)
    for x, y, c, t in ((148, 150, 0xFFD06B, -14), (337, 158, 0xF7A6D0, 14), (240, 98, 0xFF8E9E, 0)):
        with i.at(x, y, 1.22, t):
            i.paint('M -30 -34 C -50 6 -34 36 0 38 C 34 36 50 6 30 -34 L 15 -14 L 0 -42 L -15 -14 Z', c, 15)
            i.paint('M 0 -42 C -24 -14 -20 24 0 38 C 20 24 24 -14 0 -42 Z', c, 11, 3.4)
    i.paint('M 140 318 L 342 318 L 320 436 Q 318 450 302 450 L 180 450 Q 164 450 162 436 Z', 0xA9D5E4, 24)
    i.paint(box(128, 296, 226, 40, 14), 0xBFE2EC, 12)
    for x, y, s in ((205, 388, 46), (282, 398, 38), (243, 362, 24)): i.blossom(x, y, s, 0xFFF6F2, x)
    return i


def trunk(colour=0x9A6A48):
    i = Item()
    i.paint('M 216 392 C 226 330 216 290 184 242 L 206 232 C 220 256 232 262 238 240 L 262 240 C 264 268 278 262 296 226 L 314 238 C 280 288 262 330 274 392 Z', colour, 14)
    i.line('M 240 380 C 246 340 240 310 232 284', 0x6E452F, 3, 0.6); i.line('M 256 372 C 254 340 258 316 268 296', 0x6E452F, 3, 0.6)
    return i


def blossom_tree():
    i = trunk()
    r = random.Random(5)
    for x, y, s in ((140, 210, 140), (340, 206, 146), (118, 142, 124), (364, 136, 126), (188, 92, 150), (296, 88, 146), (240, 170, 200), (240, 60, 110)):
        i.paint(ellipse(x, y, s, s * 0.86), 0xF9A9BE, 24, 4, 0xB4566A)
    for x, y, s in ((150, 180, 160), (330, 176, 160), (240, 120, 210)): i.paint(ellipse(x, y, s, s * 0.8), 0xFFBDCD, 34, 0)
    spots = []
    while len(spots) < 25:
        x, y = r.uniform(80, 402), r.uniform(28, 252)
        if ((x - 240) / 176) ** 2 + ((y - 140) / 116) ** 2 < 1 and all((x - a) ** 2 + (y - b) ** 2 > 40 ** 2 for a, b in spots): spots.append((x, y))
    for x, y in spots: i.blossom(x, y, r.uniform(38, 54), r.choice((0xFFD3DC, 0xFFC1CF, 0xFFE6EA)), r.uniform(0, 72))
    for x, y, t in ((76, 186, -70), (410, 180, 74), (170, 262, 200), (318, 262, 160)): i.leaf(x, y, 34, t)
    i.paint('M 146 382 L 334 382 L 316 446 Q 314 458 300 458 L 180 458 Q 166 458 164 446 Z', 0xE9C28D, 20)
    i.paint(box(136, 366, 208, 32, 12), 0xF3D3A2, 10)
    i.line('M 172 420 L 308 420', 0xB98250, 3, 0.6)
    i.paint('M 240 424 C 212 400 196 412 200 428 C 202 440 220 440 240 424 C 260 440 278 440 280 428 C 284 412 268 400 240 424 Z', 0xF48BA0, 8, 3.4)
    i.paint(ellipse(240, 424, 18), 0xFFA9B9, 4, 3)
    return i


def melon():
    i = Item()
    i.paint(ellipse(240, 396, 400, 92), 0xD5EAF0, 20); i.paint(ellipse(240, 386, 316, 58), 0xF6FBF9, 12, 2.6, 0x9DBBC2)
    def slice_(x, y, scale, turn, seeds):
        with i.at(x, y, scale, turn):
            i.paint('M -128 -30 C -112 118 112 118 128 -30 Z', 0x5FA058, 18)
            m = i.paint('M -128 -30 C -112 118 112 118 128 -30 Z', 0x5FA058, 0, 0, opacity=0)
            for k in range(-5, 6): i.line(f'M {k * 24} 108 Q {k * 25} 84 {k * 27} 72', 0x3F7B42, 7, 0.75, clip=m)
            i.paint('M -114 -30 C -100 98 100 98 114 -30 Z', 0xF1F4C6, 8, 0)
            i.paint('M -103 -30 C -90 84 90 84 103 -30 Z', 0xF9707B, 24, 0)
            for a, b in seeds: i.paint(ellipse(a, b, 9, 15, a / 4), 0x5B332B, 3, 0)
            i.line('M -128 -30 L 128 -30', INK, 5)
    slice_(270, 214, 1.12, 16, ((-52, 0), (-18, 8), (20, 0), (54, 6), (0, 36), (-34, 36), (36, 34)))
    slice_(196, 304, 1.22, -9, ((-58, -4), (-22, 4), (18, -4), (56, 2), (-2, 34), (-40, 32), (38, 30)))
    i.blossom(370, 356, 60, 0xFFF1D8, 10); i.leaf(392, 372, 44, 120)
    return i


def surfboard():
    i = Item()
    with i.at(240, 236, 1, 7):
        board = 'M 0 -226 C 74 -150 92 40 58 196 Q 48 222 0 224 Q -48 222 -58 196 C -92 40 -74 -150 0 -226 Z'
        m = i.paint(board, 0xFFF0D2, 30)
        i.paint('M -100 -110 Q 0 -160 100 -110 L 100 -78 Q 0 -128 -100 -78 Z', 0xFF9C94, 12, 0, clip=m)
        i.paint('M -100 -64 Q 0 -114 100 -64 L 100 -46 Q 0 -96 -100 -46 Z', 0x7CC7CF, 8, 0, clip=m)
        i.paint('M -100 122 Q -50 92 0 122 Q 50 152 100 122 L 100 240 L -100 240 Z', 0x7CC7CF, 16, 0, clip=m)
        i.paint('M -100 158 Q -50 128 0 158 Q 50 188 100 158 L 100 240 L -100 240 Z', 0x5BAFC2, 16, 0, clip=m)
        i.line('M -100 122 Q -50 92 0 122 Q 50 152 100 122', 0xFFFFFF, 6, 0.85, clip=m)
        i.line('M 0 -220 L 0 220', 0xC79663, 3, 0.75)
        for x, y, s, t in ((-34, 34, 76, -118), (38, 26, 76, 112), (4, -6, 66, 8), (-22, 62, 62, -150)): i.leaf(x * 0.6, y + 6, s, t, 0x7FB868)
        i.blossom(0, 24, 88, 0xFF9DAF, 8, 2.8)
        i.blossom(-32, 72, 46, 0xFFD98C, 30)
        i.line(board, INK, 5)
        i.line('M -40 -128 Q -62 -40 -58 60', 0xFFFFFF, 8, 0.7)
    i.paint('M 116 440 C 150 412 200 424 240 416 C 290 408 350 418 374 442 Q 372 458 350 458 L 138 458 Q 116 458 116 440 Z', 0xF3D7A0, 16)
    with i.at(334, 428, 0.8, 12):
        i.paint(' '.join(('M' if k == 0 else 'L') + f' {(34 if k % 2 == 0 else 16) * sin(k * pi / 5):.1f} {-(34 if k % 2 == 0 else 16) * cos(k * pi / 5):.1f}' for k in range(10)) + ' Z', 0xFFA36B, 8)
    i.paint('M 134 444 C 128 420 150 408 164 416 C 182 408 196 424 188 444 Z', 0xFFD0D8, 8, 3.6)
    for a in (146, 161, 176): i.line(f'M 161 443 L {a} 420', 0xC9727F, 2.6, 0.8)
    return i


def pumpkin(i, x, y, size, colour, face=False):
    with i.at(x, y, size / 200):
        i.paint([ellipse(-66, 0, 92, 130), ellipse(66, 0, 92, 130)], colour, 20)
        i.paint(ellipse(-36, 2, 92, 146), colour, 20); i.paint(ellipse(36, 2, 92, 146), colour, 20); i.paint(ellipse(0, 4, 84, 152), colour, 22)
        i.paint('M -12 -62 C -10 -88 -22 -100 -30 -108 L -6 -116 C 10 -100 10 -84 14 -62 Q 0 -54 -12 -62 Z', 0x8CA15A, 8)
        if face: i.smile(0, 6, 104)


def pumpkins():
    i = Item()
    pumpkin(i, 318, 306, 236, 0xF3A24E); pumpkin(i, 152, 336, 196, 0xFBE3BC, True); pumpkin(i, 264, 392, 130, 0xF08A54)
    i.line('M 306 178 C 348 140 386 176 366 200 C 352 214 336 196 350 186', 0x7E9A4C, 6)
    i.leaf(300, 190, 78, -64, 0x97AE55); i.leaf(140, 236, 58, 60, 0x97AE55)
    for x, y, t in ((372, 424, 100), (90, 426, -96)): i.leaf(x, y, 60, t, 0xE0793F)
    for x, y in ((196, 432), (180, 420), (206, 414)): i.paint(ellipse(x, y, 20), 0xD8484F, 5, 3)
    return i


def toadstool():
    i = Item()
    i.paint('M 178 236 C 190 320 172 380 150 430 Q 240 466 330 430 C 308 380 290 320 302 236 Z', 0xFFF1DC, 26)
    i.paint('M 214 440 L 214 382 Q 214 348 240 348 Q 266 348 266 382 L 266 440 Q 240 446 214 440 Z', 0xC98A55, 10)
    i.paint(ellipse(256, 398, 9), 0xFFD25C, 2, 2)
    i.paint(ellipse(240, 304, 38), 0xFFE39A, 8); i.line('M 240 286 L 240 322', INK, 3); i.line('M 222 304 L 258 304', INK, 3)
    i.paint('M 128 262 Q 240 306 352 262 Q 330 226 240 226 Q 150 226 128 262 Z', 0xF3D3B4, 12)
    cap = 'M 52 236 C 56 118 140 56 240 56 C 340 56 424 118 428 236 Q 430 262 404 260 Q 240 222 76 260 Q 50 262 52 236 Z'
    m = i.paint(cap, 0xEA5F63, 38)
    for x, y, w, h in ((240, 112, 84, 58), (136, 154, 60, 54), (346, 158, 60, 54), (206, 196, 48, 38), (290, 204, 42, 32), (82, 222, 40, 48), (400, 226, 38, 48)):
        i.paint(ellipse(x, y, w, h), 0xFFF4E4, 9, 3, 0xC05450, clip=m)
    i.line(cap, INK, 4.5)
    i.line('M 92 156 Q 116 106 168 84', 0xFFFFFF, 9, 0.65)
    i.paint('M 92 448 C 100 418 130 424 140 408 C 152 430 170 424 178 446 Q 134 458 92 448 Z', 0x9DBD5C, 9, 3.6, 0x5F7A35)
    i.paint('M 304 448 C 310 424 334 428 344 410 C 354 430 380 424 388 448 Q 344 458 304 448 Z', 0x9DBD5C, 9, 3.6, 0x5F7A35)
    i.blossom(124, 436, 30, 0xFFE7EC); i.blossom(362, 438, 30, 0xFFE59B)
    return i


def fir(i, x, y, size, snow=False, shade=0x5FA27E):
    with i.at(x, y, size / 200):
        i.paint(box(-14, 78, 28, 34, 5), 0xA67250, 6)
        for top, wide, low in ((-18, 88, 88), (-62, 70, 36), (-104, 50, -16)):
            i.paint(f'M 0 {top - 26} C {wide * 0.4} {top + 14} {wide * 0.8} {low - 18} {wide} {low - 6} Q {wide * 0.8} {low + 12} {wide * 0.5} {low - 2} Q {wide * 0.25} {low + 16} 0 {low} Q {-wide * 0.25} {low + 16} {-wide * 0.5} {low - 2} Q {-wide * 0.8} {low + 12} {-wide} {low - 6} C {-wide * 0.8} {low - 18} {-wide * 0.4} {top + 14} 0 {top - 26} Z', shade, 18, 4 * 200 / size if size < 200 else 4, 0x3E6E57)
            if snow: i.paint(f'M 0 {top - 26} C {wide * 0.3} {top + 8} {wide * 0.4} {top + 26} {wide * 0.42} {top + 34} Q {wide * 0.2} {top + 22} 0 {top + 38} Q {-wide * 0.2} {top + 22} {-wide * 0.42} {top + 34} C {-wide * 0.4} {top + 26} {-wide * 0.3} {top + 8} 0 {top - 26} Z', 0xFFFFFF, 9, 0)


def star(i, x, y, size, colour=0xFFD25C, turn=0):
    with i.at(x, y, size / 80, turn):
        i.paint('M 0 -40 Q 6 -14 12 -13 L 38 -12 Q 40 -10 20 6 L 24 32 Q 22 36 0 20 L -24 32 Q -26 30 -20 6 L -38 -12 Q -38 -14 -12 -13 Q -6 -14 0 -40 Z', colour, 10, 4.5 * 80 / max(size, 60), 0xB07432)


def snowglobe():
    i = Item()
    ball = ellipse(240, 194, 326)
    m = i.paint(ball, 0xCFE9F5, 40, 0)
    i.paint('M 60 262 Q 150 214 250 246 Q 340 214 430 262 L 430 380 L 60 380 Z', 0xFFFFFF, 20, 0, clip=m)
    fir(i, 170, 214, 140, True); fir(i, 326, 224, 108, True, 0x7DB79A)
    i.paint('M 206 262 L 206 212 L 244 178 L 284 212 L 284 262 Z', 0xF6C79C, 12, 3.6)
    i.paint('M 192 218 L 244 168 L 298 218 Q 300 226 288 224 L 244 188 L 202 224 Q 190 226 192 218 Z', 0xFFFFFF, 8, 3.4)
    i.paint(box(236, 230, 22, 32, 8), 0xC9695E, 5, 3); i.paint(ellipse(222, 222, 14), 0xFFE58A, 3, 2.4); i.paint(ellipse(270, 222, 14), 0xFFE58A, 3, 2.4)
    r = random.Random(8)
    for _ in range(26):
        a, d = r.uniform(0, 2 * pi), 148 * r.random() ** 0.5
        i.paint(ellipse(240 + d * cos(a), 186 + d * sin(a) * 0.9, r.uniform(5, 11)), 0xFFFFFF, 0, 0, opacity=0.95)
    i.line(ball, 0x7E9DB4, 5)
    i.line('M 104 160 Q 122 92 184 64', 0xFFFFFF, 14, 0.85); i.line('M 98 194 L 98 186', 0xFFFFFF, 13, 0.85)
    i.paint('M 118 358 L 362 358 L 388 432 Q 390 450 370 450 L 110 450 Q 90 450 92 432 Z', 0xE98E99, 22)
    i.paint(box(112, 336, 256, 34, 15), 0xF7B4B9, 11)
    for x in (156, 240, 324): star(i, x, 412, 42, 0xFFE08A)
    return i


def twinkle():
    i = Item()
    i.paint(box(218, 380, 44, 40, 6), 0xA67250, 8)
    fir(i, 240, 232, 340, False, 0x67A884)
    tiers = ('M 150 176 Q 236 226 322 186', 'M 112 262 Q 236 330 366 268', 'M 82 350 Q 232 418 398 352')
    for d in tiers: i.line(d, 0xF3CF7E, 7); i.line(d, 0xFFF0BE, 3)
    colours = (0xF77F8C, 0xFFD25C, 0x8CC8E8, 0xF7A6D0)
    for k, (x, y) in enumerate(((198, 200), (272, 206), (156, 284), (234, 302), (316, 288), (124, 366), (196, 388), (282, 388), (356, 366), (236, 148))):
        i.glow(x, y, 44, 0xFFF1B8, 0.7); i.paint(ellipse(x, y, 27), colours[k % 4], 7, 3)
        i.line(f'M {x - 6} {y - 5} L {x - 4} {y - 7}', 0xFFFFFF, 4, 0.9)
    i.glow(240, 50, 70, 0xFFE58A, 0.5); star(i, 240, 48, 72)
    i.paint('M 160 402 L 320 402 L 308 452 Q 306 462 294 462 L 186 462 Q 174 462 172 452 Z', 0xE4C08E, 14)
    i.line('M 170 422 L 310 422', 0xB98250, 3, 0.6); i.line('M 173 442 L 306 442', 0xB98250, 3, 0.6)
    i.paint(box(326, 408, 72, 54, 6), 0xF7A6B4, 10); i.paint(box(355, 408, 14, 54, 2), 0xFFF0D2, 4, 0)
    i.paint('M 362 408 C 340 384 328 396 334 406 Z M 362 408 C 384 384 396 396 390 406 Z', 0xFFF0D2, 5, 3.4)
    i.paint(box(94, 420, 56, 42, 6), 0x9BCBE0, 9); i.paint(box(94, 434, 56, 11, 1), 0xFFF0D2, 4, 0); i.line(box(94, 420, 56, 42, 6))
    return i


def globe():
    i = Item()
    i.paint('M 164 428 Q 170 398 222 396 L 222 370 L 258 370 L 258 396 Q 310 398 316 428 Q 316 446 296 446 L 184 446 Q 164 446 164 428 Z', 0xC98A55, 16)
    i.line('M 128 74 C 20 170 60 352 240 366 C 310 368 364 340 392 292', INK, 23); i.line('M 128 74 C 20 170 60 352 240 366 C 310 368 364 340 392 292', 0xEDBB5F, 14)
    sea = ellipse(244, 200, 286)
    m = i.paint(sea, 0x9ED3EA, 42)
    for d in ('M 150 90 C 190 66 246 74 252 104 C 256 132 214 126 208 152 C 204 176 236 176 226 204 C 214 226 186 206 168 186 C 146 176 120 160 126 128 Z',
              'M 222 226 C 252 214 278 232 272 262 C 266 292 244 318 230 312 C 216 296 208 246 222 226 Z',
              'M 300 96 C 340 90 392 130 396 176 C 398 206 360 204 350 184 C 330 178 296 180 290 150 C 286 126 282 102 300 96 Z',
              'M 318 210 C 344 204 356 222 346 250 C 338 272 320 276 314 254 C 306 238 304 216 318 210 Z'):
        i.paint(d, 0xA8CD7C, 14, 3, 0x6F9550, clip=m)
    i.line(sea)
    i.line('M 136 156 Q 154 108 196 86', 0xFFFFFF, 11, 0.75)
    i.paint(ellipse(126, 74, 28), 0xFFD25C, 7); i.paint(ellipse(394, 290, 24), 0xFFD25C, 6)
    i.blossom(296, 424, 40, 0xFFD3DC); i.blossom(196, 426, 28, 0xFFE6EA, 20)
    return i


def moon():
    i = Item()
    i.glow(240, 186, 330, 0xFFE9A8, 0.75)
    i.paint('M 292 34 C 156 20 78 116 96 220 C 112 318 214 372 316 326 C 344 312 350 296 322 294 C 236 288 192 230 200 164 C 206 112 246 78 296 64 C 320 56 320 38 292 34 Z', 0xFFE28E, 34, 5, 0xC08A3C)
    with i.at(148, 206, 0.86, -8): i.smile(-2, 0, 78)
    for x, y, s in ((250, 306, 18), (128, 128, 20), (176, 292, 14), (206, 78, 14)): i.paint(ellipse(x, y, s), 0xF6CB6C, 4, 0)
    i.line('M 296 60 L 312 128', 0xC08A3C, 3.6); star(i, 316, 164, 84, 0xFFF0B6, 10)
    i.paint('M 226 338 L 254 338 L 258 396 L 222 396 Z', 0xEDBB5F, 8)
    i.paint('M 142 432 Q 150 390 240 390 Q 330 390 338 432 Q 338 448 318 448 L 162 448 Q 142 448 142 432 Z', 0xD9A6C9, 18)
    i.paint([ellipse(178, 428, 66, 44), ellipse(222, 420, 74, 58), ellipse(268, 428, 70, 46)], 0xFFFFFF, 12, 4, 0xA789A8)
    i.paint([ellipse(178, 430, 60, 38), ellipse(222, 423, 68, 50), ellipse(268, 430, 64, 40)], 0xFFFFFF, 14, 0)
    return i


def trophy():
    i = Item()
    for s in (-1, 1):
        with i.at(240, 0, (s, 1)):
            i.line('M 88 104 C 170 82 176 206 72 220', INK, 27); i.line('M 88 104 C 170 82 176 206 72 220', 0xF6C455, 18); i.line('M 92 100 C 150 92 160 150 130 186', 0xFFEDB0, 5, 0.8)
    i.paint('M 214 264 L 266 264 L 274 362 L 206 362 Z', 0xEDB549, 10)
    i.paint(ellipse(240, 306, 66, 26), 0xF9CF6A, 8)
    i.paint('M 134 72 L 346 72 C 350 188 320 274 240 280 C 160 274 130 188 134 72 Z', 0xF9C958, 34)
    i.paint(ellipse(240, 72, 218, 42), 0xD9973A, 8); i.paint(ellipse(240, 78, 184, 24), 0xB9762E, 0, 0)
    i.line('M 160 106 C 160 168 172 210 198 238', 0xFFFFFF, 12, 0.75)
    i.blossom(244, 176, 128, 0xFFB4C4, 0, 3.6)
    i.paint(box(158, 356, 164, 34, 10), 0xC98A55, 10); i.paint(box(134, 386, 212, 62, 13), 0xB87847, 16)
    i.paint(box(190, 402, 100, 30, 8), 0xFFE08A, 7, 3.4)
    for x in (214, 240, 266): star(i, x, 417, 21, 0xF7898F)
    return i


ORDER = [tulips, blossom_tree, melon, surfboard, pumpkins, toadstool, snowglobe, twinkle, globe, moon, trophy]

def finished(k): return ORDER[k]().cell()


if __name__ == '__main__':
    with Pool() as pool: cells = pool.map(finished, range(len(ORDER)))
    sheet = Image.new('RGBA', (480 * 4, 480 * 3))
    for k, cell in enumerate(cells): sheet.paste(cell, (480 * (k % 4), 480 * (k // 4)))
    sheet.save(Path(__file__).resolve().parents[1] / 'Artwork' / 'Seasons.png')
