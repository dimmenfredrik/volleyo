"""Props for the stops on the season map (eleven-godot/places.gd), in the Oddballs ink: thick line
round the outside, thinner where parts meet, flat colour with one shade.

    python tools/places/props.py eleven-godot/places [name ...]

What the keepers of the stops wear is in tools/figures/oddball_gear.py.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "figures"))
from oddball_lib import *  # noqa: E402,F403
import oddball_gear  # noqa: E402

WOOD = ("#b9774a", "#8a5232")
DARK = ("#7a4a30", "#573220")
STEEL = ("#dfe6f2", "#a3b0c8")
GOLD = ("#ffcf45", "#d9951f")
CREAM = ("#fff6e0", "#e2cfa6")
TEAL = ("#54c9b4", "#2f8f86")
RED = ("#f0574f", "#b8333d")
BLUE = ("#4c8df0", "#2f5fb8")
PURPLE = ("#9a62d8", "#673a9e")
GREEN = ("#6cc759", "#3f8f42")
GLASS = ("#c8f0ff", "#8cc6e6")


class Prop(Art):
    def __init__(self, w, h):
        self.size, self.out = (w, h), []


def box(x0, y0, x1, y1, lean=0, amp=1.0, seed=1):
    return blob([(x0 + lean, y0, 1), (x1 + lean, y0, 1), (x1, y1, 1), (x0, y1, 1)], amp, seed)


# ---------- the physio ----------
def bench():
    a = Prop(620, 260)
    for x, t in ((110, -14), (500, 14)):                       # legs and wheels
        a.shape(tube([(x, 90), (x + t, 214)], (12, 11)), STEEL, (x + 4, 130, 9, 90), 8)
        a.shape(ell(x + t, 228, 20), ("#4b4660", "#2d283a"), None, 7)
        a.dot(x + t, 228, 6, "#dfe6f2")
    a.shape(tube([(112, 164), (500, 164)], (8, 8)), STEEL, None, 7)
    a.shape(box(40, 62, 580, 112, 0, 1.6, 3), TEAL, (300, 66, 330, 26), 9)
    sheet = blob([(120, 50, 1), (470, 50, 1), (476, 120), (452, 146), (420, 122), (380, 142), (330, 122), (280, 144), (230, 122), (180, 142), (140, 124), (114, 132)], 1.2, 5)
    a.shape(sheet, WHITE, (300, 60, 220, 62), 7)
    for x in (200, 300, 400):
        a.brush([(x, 64), (x - 6, 104)], 4, "#9fabc8", (.3, .3))
    a.shape(blob([(44, 62), (50, 28), (96, 20), (142, 30), (146, 62), (96, 70)], 1.6, 4), WHITE, (104, 36, 46, 26), 8)   # pillow
    return a


def lamp():
    a = Prop(260, 300)
    a.shape(tube([(130, -20), (130, 80), (116, 150)], (7, 7, 8)), STEEL, None, 7)
    a.shape(blob([(98, 148), (134, 142), (150, 160), (92, 164)], .6, 2), STEEL, None, 7)
    a.shape(blob([(36, 236), (54, 180), (120, 156), (188, 180), (212, 236, 1), (124, 252)], 1.4, 3), STEEL, (150, 186, 70, 50), 9)
    a.shape(ell(124, 238, 84, 20, 0, 1, 2), ("#fff3b0", "#ffd95c"), (124, 234, 64, 13), 7)
    return a


def shelf():
    a = Prop(340, 330)
    a.shape(box(24, 20, 316, 312, 0, 1.6, 2), WHITE, (190, 130, 170, 190), 9)
    a.shape(box(42, 38, 298, 294, 0, 1, 3), ("#bfe3e0", "#8fc2c4"), (190, 130, 140, 160), 6)
    def bottle(x, y, w, h, col, cap):
        a.shape(blob([(x - w, y, 1), (x - w, y - h * .62), (x - w * .4, y - h * .8), (x - w * .4, y - h, 1), (x + w * .4, y - h, 1), (x + w * .4, y - h * .8), (x + w, y - h * .62), (x + w, y, 1)], .5, int(x)), col, (x + 4, y - h * .5, w, h), 5.5)
        a.shape(box(x - w * .5, y - h - 8, x + w * .5, y - h + 4, 0, .3), cap, None, 5)
        a.shape(box(x - w * .7, y - h * .5, x + w * .7, y - h * .18, 0, .3), "#fff6e0", None, 3.5)
    for row_y, items in ((124, ((76, 15, 58, RED, "#fff6e0"), (118, 13, 44, BLUE, "#4b4660"), (160, 18, 66, GREEN, "#fff6e0"))),
                         (208, ((210, 16, 60, PURPLE, "#ffcf45"), (252, 15, 46, GOLD, "#4b4660"))),
                         (288, ((74, 17, 60, GLASS, "#f0574f"), (118, 13, 40, RED, "#4b4660")))):
        a.shape(box(42, row_y, 298, row_y + 11, 0, .5), STEEL, None, 5.5)
        for x, w, h, col, cap in items:
            bottle(x, row_y, w, h, col, cap)
    for x, y in ((224, 104), (262, 104), (243, 74)):           # rolls of tape
        a.shape(ell(x, y, 19, 18, 0, .5, x), WHITE, (x + 3, y - 3, 14, 13), 5.5)
        a.shape(ell(x, y, 7, 7), "#8fc2c4", None, 4)
    a.shape(ell(88, 182, 20, 20), ("#ffffff", "#c8d0e4"), None, 5.5)     # a football, naturally
    a.fill(star(88, 182, 9, 0, 5, .8), INK)
    a.shape(blob([(178, 262), (184, 236), (212, 226), (240, 236), (246, 262), (232, 272, 1), (230, 288, 1), (194, 288, 1), (192, 272, 1)], .5, 3), ("#fff3d6", "#e3cb98"), (218, 246, 28, 30), 6)  # somebody's skull
    for x in (200, 224):
        a.dot(x, 256, 8)
    for x in (206, 218):
        a.ink([(x, 278), (x, 287)], 3.5, closed=False, heavy=False)
    return a


def poster():
    a = Prop(230, 290)
    a.shape(move(box(26, 20, 204, 270, 0, 1.4, 3), rot=-2, about=(115, 145)), CREAM, (130, 110, 100, 150), 8)
    a.fill(star(115, 50, 13, 0, 5, .5), "#f0574f")
    # a leg, and where it hurts
    a.shape(tube([(92, 84), (104, 146), (96, 206)], (23, 17, 13)), ("#8fd07e", "#5b9f58"), (100, 140, 14, 70), 6)
    a.shape(blob([(82, 204), (110, 204), (148, 222), (146, 240, 1), (80, 240, 1)], .8, 2), RED, (120, 214, 30, 16), 6)
    for r in (26, 16, 6):
        a.ink(ell(103, 146, r), 4.5, "#f0574f", heavy=False)
    a.brush([(182, 118), (150, 128), (134, 138)], 6, "#f0574f", (.3, 1))
    a.brush([(136, 124), (132, 140), (148, 144)], 5, "#f0574f", (.5, .5))
    for y, x in ((66, 186), (176, 188), (192, 178)):
        a.brush([(134, y + 16), (x, y + 14)], 5, "#a08a66", (.6, .6))
    return a


def spray():
    a = Prop(120, 210)
    a.shape(blob([(28, 74), (60, 62), (92, 74), (96, 190, 1), (60, 198), (24, 190, 1)], .8, 2), BLUE, (68, 120, 24, 74), 8)
    a.shape(box(44, 30, 76, 66, 0, .5), WHITE, None, 7)
    a.shape(box(34, 14, 82, 34, 0, .5), RED, None, 7)
    a.shape(box(28, 102, 92, 152, 0, .5), WHITE, None, 5)
    a.fill(box(54, 108, 66, 146, 0, 0), "#f0574f")
    a.fill(box(42, 121, 78, 133, 0, 0), "#f0574f")
    return a


# ---------- the treasure chest ----------
def chest_front(a, y0, y1):
    a.shape(blob([(60, y0, 1), (440, y0, 1), (426, y1, 1), (74, y1, 1)], 1.8, 3), WOOD, (270, y0 + 20, 180, y1 - y0 - 24), 11)
    for y in (y0 + (y1 - y0) * .36, y0 + (y1 - y0) * .68):
        a.brush([(72, y), (250, y + 3), (430, y)], 5, "#573220", (.6, .6))
    for x, w in ((92, 34), (374, 34)):
        a.shape(box(x, y0 + 3, x + w, y1 - 3, 0, .8, x), GOLD, (x + 20, y0 + 40, 14, 80), 7)
        for y in (y0 + 24, y1 - 24):
            a.dot(x + w / 2, y, 5, "#8a5a10")


def lock(a, y, k=1.0):
    a.shape(blob([(214, y, 1), (286, y, 1), (290, y + 50), (250, y + 72), (210, y + 50)], .8, 2), GOLD, (262, y + 22, 26, 34), 8)
    a.dot(250, y + 26, 9)
    a.fill([(245, y + 28), (255, y + 28), (259, y + 50), (241, y + 50)], INK)


def chest_shut():
    a = Prop(500, 380)
    chest_front(a, 200, 356)
    lid = blob([(50, 206, 1), (56, 136), (110, 88), (250, 76), (390, 88), (444, 136), (450, 206, 1)], 1.8, 4)
    a.shape(lid, WOOD, (280, 126, 170, 60), 11)
    a.brush([(72, 144), (250, 122), (428, 144)], 5, "#573220", (.5, .5))
    for x in (92, 374):
        a.shape(clip(lid, [(x, 0), (x + 34, 0), (x + 34, 400), (x, 400)]), GOLD, (x + 20, 130, 14, 60), 7)
    a.shape(box(46, 190, 454, 214, 0, 1, 2), GOLD, (280, 194, 200, 9), 8)
    lock(a, 184)
    return a


def chest_open():
    a = Prop(500, 380)
    lid = blob([(58, 176, 1), (44, 96), (78, 36), (250, 18), (422, 36), (456, 96), (442, 176, 1)], 1.8, 4)
    a.shape(lid, DARK, (280, 60, 180, 56), 11)
    a.shape(blob([(82, 176, 1), (72, 104), (100, 60), (250, 46), (400, 60), (428, 104), (418, 176, 1)], 1.2, 5), ("#c23f58", "#7d2140"), (280, 96, 140, 60), 7)
    a.fill(blob([(66, 170), (434, 170), (430, 214), (70, 214)], 1, 2), "#3a1a1e")
    heap = [ell(110 + i * 28, 190 - 17 * math.sin(math.pi * i / 10) - (i % 2) * 8, 21, 15, (i * 37) % 40 - 20, .6, i + 1) for i in range(11)]
    a.union(heap, GOLD, [(116 + i * 28, 182 - 17 * math.sin(math.pi * i / 10) - (i % 2) * 8, 18, 10) for i in range(11)], 13)
    for c in heap[::2]:
        a.ink(c, 4, "#8a5a10", heavy=False)
    chest_front(a, 200, 356)
    a.shape(box(46, 190, 454, 214, 0, 1, 2), GOLD, (280, 194, 200, 9), 8)
    lock(a, 200)
    return a


# ---------- the mystery tent ----------
def tent():
    a = Prop(760, 560)
    body = blob([(380, 60, 1), (440, 150), (560, 214), (700, 244, 1), (672, 540, 1), (88, 540, 1), (60, 244, 1), (200, 214), (320, 150)], 2.2, 4)
    a.shape(body, PURPLE, (430, 300, 300, 260), 12)
    for x0, x1, t0, t1 in ((150, 236, 356, 366), (524, 610, 394, 404), (330, 430, 374, 386)):
        for window in ([(t0, 40), (t1, 40), (x1, 250), (x0, 250)], [(x0, 248), (x1, 248), (x1 + (x1 - 380) * -.06, 560), (x0 + (x0 - 380) * -.06, 560)]):
            a.fill(clip(body, window), "#ffcf45")
    a.ink(body, 12)
    door = blob([(380, 250, 1), (430, 330), (470, 540, 1), (290, 540, 1), (330, 330)], 1.4, 3)
    a.shape(door, ("#2a123e", "#160822"), (380, 520, 80, 120), 9)
    for s in (-1, 1):                                          # the flaps, tied back
        f = [(380, 246, 1), (380 + s * 30, 330), (380 + s * 62, 420), (380 + s * 90, 540, 1), (380 + s * 142, 540, 1), (380 + s * 112, 420), (380 + s * 70, 310)]
        a.shape(blob(f, 1.2, 5), ("#c08af0", "#8450bd"), (380 + s * 96, 400, 40, 160), 8)
        a.shape(ell(380 + s * 86, 424, 17, 11, s * 20), GOLD, None, 6)
    scallops = [ell(96 + i * 71, 250 - abs(i - 4) * -2, 37, 30, 0, .8, i + 1) for i in range(9)]
    for i, c in enumerate(scallops):
        a.shape(clip(c, half(380, 244, 0, False, 900)), GOLD if i % 2 else PURPLE, None, 7)
    a.shape(tube([(380, 74), (380, 26)], (6, 5)), WOOD, None, 7)
    a.shape(blob([(384, 14, 1), (448, 26), (384, 48, 1)], 1, 2), RED, (410, 24, 30, 10), 7)
    x, y = 380, 188                                            # it looks at you
    a.shape(ell(x, y, 50, 33, 0, 1, 2), CREAM, (x + 8, y - 6, 42, 24), 8)
    a.shape(ell(x, y, 20, 21), ("#54c9b4", "#2f8f86"), None, 6)
    a.dot(x, y, 9)
    a.dot(x + 5, y - 6, 4, "#ffffff")
    return a


def ball():
    a = Prop(300, 330)
    a.shape(blob([(82, 300, 1), (104, 256), (196, 256), (218, 300, 1), (150, 316)], 1, 2), GOLD, (170, 270, 50, 24), 9)
    a.shape(ell(150, 150, 122, 120, 0, 1.4, 3), ("#b9a6ff", "#7a5ad0"), (172, 126, 98, 94), 10)
    swirl = [(150 + 62 * t * math.cos(t * 9), 158 + 56 * t * math.sin(t * 9)) for t in [i / 40 for i in range(4, 41)]]
    a.brush(swirl, 12, "#e4dbff", (.2, .5))
    a.brush([(66, 128), (84, 84), (118, 60)], 15, "#ffffff", (.4, .4))
    a.dot(62, 158, 7, "#ffffff")
    return a


def cloth():
    a = Prop(620, 250)
    c = blob([(40, 60), (310, 20), (580, 60), (600, 236, 1), (520, 214), (440, 238), (360, 214), (270, 238), (180, 214), (100, 238), (20, 236, 1)], 1.6, 3)
    a.shape(c, ("#5a2f96", "#3b1a6c"), (330, 90, 290, 90), 10)
    a.shape(ell(310, 58, 268, 38, 0, 1.2, 2), ("#7b48c4", "#5a2f96"), (330, 50, 230, 26), 8)
    for x, y, r in ((110, 150, 17), (220, 172, 13), (320, 146, 18), (430, 170, 13), (520, 146, 17)):
        a.fill(star(x, y, r, x % 30, 5, .45), "#ffcf45")
    return a


def boots():
    a = Prop(330, 230)
    for dx, dy in ((66, -26), (0, 0)):
        up = blob([(58 + dx, 66 + dy, 1), (124 + dx, 58 + dy, 1), (138 + dx, 104 + dy), (196 + dx, 124 + dy), (236 + dx, 156 + dy), (230 + dx, 184 + dy, 1), (54 + dx, 184 + dy, 1), (44 + dx, 130 + dy)], 1.2, 3)
        a.shape(up, GOLD, (150 + dx, 110 + dy, 84, 50), 9)
        a.shape(blob([(44 + dx, 176 + dy, 1), (238 + dx, 176 + dy, 1), (228 + dx, 194 + dy), (50 + dx, 194 + dy)], .6, 2), WHITE, None, 7)
        for x in (70, 116, 170, 212):
            a.shape(box(x + dx, 194 + dy, x + 16 + dx, 210 + dy, 0, .2), ("#4b4660", "#2d283a"), None, 5)
        for k in range(3):
            a.brush([(116 + k * 17 + dx, 104 + k * 8 + dy), (140 + k * 17 + dx, 88 + k * 10 + dy)], 7, "#ffffff", (.6, .6))
    return a


# ---------- the village ----------
def stall(cols, goods):
    """An awning, two poles and a counter, 360 wide. The keeper stands behind, between y 150 and 330."""
    back, front = Prop(420, 470), Prop(420, 470)
    a = back
    for x in (52, 368):
        a.shape(box(x - 9, 90, x + 9, 456, 0, .6, x), WOOD, None, 8)
    a.fill(box(60, 110, 360, 380, 0, .6), "#2a1c46")
    a = front
    a.shape(blob([(30, 320, 1), (390, 320, 1), (380, 456, 1), (40, 456, 1)], 1.4, 3), WOOD, (240, 350, 170, 76), 9)
    for x in (110, 180, 250, 320):
        a.brush([(x, 346), (x + 2, 446)], 5, "#573220", (.5, .5))
    a.shape(box(18, 304, 402, 330, 0, 1.2, 2), CREAM, (240, 306, 180, 12), 8)
    edge = 126
    for k in range(7):
        x0, x1, t0, t1 = 14 + k * 56, 14 + (k + 1) * 56, 40 + k * 48.6, 40 + (k + 1) * 48.6
        lap = blob([(t0, 26, 1), (t1, 26, 1), (x1, edge, 1), (x1 - 6, edge + 26), ((x0 + x1) / 2, edge + 36), (x0 + 6, edge + 26), (x0, edge, 1)], .5, k + 1)
        a.shape(lap, cols if k % 2 == 0 else CREAM, ((x0 + x1) / 2 + 6, 60, 40, 70), 6)
    a.ink([(40, 26), (380, 26), (406, edge), (400, edge + 26)], 9, closed=False)
    a.ink([(40, 26), (14, edge), (20, edge + 26)], 9, closed=False)
    goods(a)
    return back, front


def g_training(a):
    a.shape(tube([(64, 286), (136, 286)], (7, 7)), STEEL, None, 6)
    for x in (58, 142):
        a.shape(box(x - 11, 262, x + 11, 308, 0, .6, x), ("#4b4660", "#2d283a"), None, 7)
    for x in (300, 350):
        a.shape(blob([(x - 22, 304, 1), (x - 5, 256), (x + 5, 256), (x + 22, 304, 1)], .5, 2), ("#ff9a3c", "#d86a1c"), (x + 6, 270, 14, 40), 7, [([(0, 276), (420, 276), (420, 287), (0, 287)], "#ffffff")])


def g_coach(a):
    for x, k in ((74, 1), (128, 1), (340, 1)):
        a.ink(ell(x + 26, 280, 12, 13), 12, heavy=False)
        a.ink(ell(x + 26, 280, 12, 13), 5, "#ffcf45", heavy=False)
        a.shape(box(x - 20, 258, x + 20, 304, 0, .7, x), GOLD, (x + 6, 270, 14, 34), 7)
        a.union([ell(x - 12, 256, 12), ell(x + 2, 250, 14), ell(x + 15, 257, 11)], WHITE, None, 10)


def g_lab(a):
    for x, col, h in ((74, GREEN, 50), (132, PURPLE, 38), (340, ("#ff7ac0", "#c04488"), 52)):
        f = blob([(x - 8, 304 - h - 16, 1), (x + 8, 304 - h - 16, 1), (x + 9, 304 - h * .6), (x + 28, 298), (x + 20, 306, 1), (x - 20, 306, 1), (x - 28, 298), (x - 9, 304 - h * .6)], .6, 2)
        a.fill(f, GLASS[0])
        a.fill(clip(f, half(x, 304 - h * .42, 4, False)), col[0])
        a.ink(f, 7)
        a.dot(x + 5, 294, 4, "#ffffff")
        for r, dy in ((6, 12), (4, 28)):
            a.shape(ell(x + (4 if r > 5 else -6), 304 - h - 20 - dy, r), col, None, 3.5)


def g_market(a):
    a.shape(move(box(50, 252, 122, 306, 0, 1, 2), rot=-7, about=(86, 280)), CREAM, (92, 270, 34, 26), 7)
    for y in (266, 277):
        a.brush([(62, y + 2), (108, y - 4)], 4, "#a08a66", (.5, .5))
    a.brush([(66, 294), (78, 284), (84, 294), (102, 284)], 4.5, "#4c8df0", (.5, .5))
    shirt = blob([(312, 252, 1), (330, 246), (346, 246), (364, 252, 1), (386, 270, 1), (374, 284, 1), (362, 276, 1), (362, 306, 1), (314, 306, 1), (314, 276, 1), (302, 284, 1), (290, 270, 1)], .6, 3)
    a.shape(shirt, BLUE, (346, 268, 26, 34), 7)
    a.brush([(332, 276), (340, 270), (340, 294)], 6, "#ffffff", (.8, .8))


def g_mystery(a):
    a.shape(blob([(66, 306, 1), (74, 290), (116, 290), (124, 306, 1)], .4, 2), GOLD, None, 6)
    a.shape(ell(95, 264, 30, 29, 0, .6, 2), ("#b9a6ff", "#7a5ad0"), (101, 258, 24, 22), 7)
    a.brush([(78, 262), (86, 248), (98, 244)], 6, "#ffffff", (.4, .4))
    for i, (x, t) in enumerate(((308, -16), (334, 0), (360, 16))):
        a.shape(move(box(x - 15, 254, x + 15, 304, 0, .4, i + 1), rot=t, about=(x, 300)), PURPLE, None, 6)
        a.fill(star(x + t * .4, 278, 8, t), "#ffcf45")


def village():
    """The far side of the square: crooked houses, 1280 wide."""
    a = Prop(1280, 330)
    walls = [("#e8a65c", "#b87438"), ("#d96a5a", "#a13f44"), ("#7fb7a8", "#4d8480"), ("#e9c878", "#b98f48"), ("#a987c9", "#745596"), ("#d98a5a", "#a35b3c"), ("#79a6d6", "#4a72a6")]
    roofs = [("#7b3b4c", "#532437"), ("#4a4778", "#302d55"), ("#8a4b35", "#5e2f25")]
    x = -30
    for i in range(9):
        w, h = (150, 176, 138, 168, 150, 184, 142, 172, 160)[i], (150, 196, 128, 182, 140, 204, 134, 186, 150)[i]
        lean = (-8, 6, 10, -6, 8, -10, 6, -8, 8)[i]
        top = 322 - h
        a.shape(blob([(x + lean, top, 1), (x + w + lean, top, 1), (x + w, 326, 1), (x, 326, 1)], 1.6, i + 1), walls[i % 7], (x + w * .62, top + h * .4, w * .5, h * .62), 8)
        a.shape(blob([(x - 14 + lean, top + 8, 1), (x + w * .5 + lean * 2, top - 74, 1), (x + w + 14 + lean, top + 8, 1)], 2.2, i + 3), roofs[i % 3], (x + w * .66, top - 26, w * .5, 40), 8)
        for k in range(2):
            for r in range(2 if h > 170 else 1):
                wx, wy = x + w * (.27 + k * .46) + lean * .6, top + 40 + r * 62
                a.shape(blob([(wx - 15, wy - 19, 1), (wx + 15, wy - 19, 1), (wx + 14, wy + 19, 1), (wx - 14, wy + 19, 1)], .8, i + k), ("#ffe58a", "#ffc94a") if (i + k + r) % 3 else ("#3b355e", "#28234a"), None, 6)
                a.ink([(wx, wy - 18), (wx, wy + 18)], 4, closed=False, heavy=False)
                a.ink([(wx - 14, wy), (wx + 14, wy)], 4, closed=False, heavy=False)
        x += w - 6
    return a


PROPS = {"bench": bench, "lamp": lamp, "shelf": shelf, "poster": poster, "spray": spray,
         "chest_shut": chest_shut, "chest_open": chest_open, "tent": tent, "ball": ball, "cloth": cloth, "boots": boots, "village": village}
STALLS = {"training": (GREEN, g_training), "coach": (RED, g_coach), "lab": (TEAL, g_lab), "market": (BLUE, g_market), "mystery": (PURPLE, g_mystery)}

KEEPERS = ["physio", "seer", "training", "coach", "lab", "market"]

if __name__ == "__main__":
    out, only = sys.argv[1], sys.argv[2:]
    for name, f in PROPS.items():
        if not only or name in only:
            f().save("%s/%s.svg" % (out, name))
    for name, (cols, goods) in STALLS.items():
        if not only or name in only:
            for part, art in zip(("back", "front"), stall(cols, goods)):
                art.save("%s/stall_%s_%s.svg" % (out, name, part))
    for who in KEEPERS:
        if not only or who in only:
            hat = Art("hat")
            getattr(oddball_gear, who + "_hat")(hat)
            hat.save("%s/../looks/oddball/gear_%s_hat.svg" % (out, who))
