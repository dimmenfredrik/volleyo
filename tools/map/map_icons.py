"""Season map node icons, in the same Oddballs ink as the relic icons (tools/relics/icons.py):
one thick line round the outer silhouette, medium lines where parts overlap, thin lines for
detail, flat colour with one shade and one light band. Plain paths only: no filters, masks,
text or images, so Godot's ThorVG draws them as they are.

    python tools/map/map_icons.py [OUT_DIR] [id ...]

OUT_DIR defaults to eleven-godot/map/icons. They are drawn on a 360 px canvas and shown on the
map at about 60 px, so every part is big and the silhouettes are simple. The stops (match, tough
match, village, tent, physio, chest) have a paper edge and stand straight on the map.
"""
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "relics"))
sys.path.insert(0, os.path.join(HERE, "..", "figures"))
from oddball_lib import INK, blob, ell, clip, move, smooth, star, wobble, half, eye, row, mouth  # noqa: E402
from icons import (new, fit, line, band, lit, outline, arc, glint, Ribbon, flame, OUT_W, MID_W, THIN_W,  # noqa: E402
                   GOLD, RUBY, BONE, MOSS, WOOD, PURPLE, ORANGE, TIN)

ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
BALL = ("#fbf8f0", "#c3c8db", "#ffffff", "#8e93ad")
PATCH = ("#2f2b3d", "#17141f", "#5d5878")
GRASS = ("#5cb33c", "#37801f", "#9ade6a", "#245a14")
NAVY = ("#2c4a8c", "#1b2f5e", "#5f84cf", "#101c3c")
SKY = ("#3f86e6", "#2556ad", "#8cc0ff", "#173a7a")
CREAM = ("#fff3d6", "#e3cb98", "#ffffff", "#c5aa76")
TILE = ("#e0613f", "#a63c25", "#ff9a72", "#6e2413")
SLATE = ("#4f86b8", "#335d86", "#8ab8e0", "#1f3a57")
WALL = ("#fbe9c4", "#dcbf8c", "#fff8e6", "#b0915a")
LAMP = ("#ffd75e", "#f0a630")
FIRE = ("#e2491d", "#ff9a2e", "#ffe27a", "#9a2410")


def tufts(x0, x1, base, tip_lo, tip_hi, n, seed, round_base=14):
    """A clump of grass: blades with sharp tips standing on a rounded base."""
    rnd = random.Random(seed)
    pts = [(x0 + 6, base + round_base * .6), (x0, base - 4)]
    for i in range(n):
        t0 = (i + .5) / n
        x = x0 + (x1 - x0) * t0 + rnd.uniform(-5, 5)
        lean = rnd.uniform(-10, 10) + (x - (x0 + x1) / 2) * .12
        h = rnd.uniform(tip_lo, tip_hi) * (1 - abs(t0 - .5) * .7)
        pts.append((x - (x1 - x0) / n * .38, base - h * .35))
        pts.append((x + lean, base - h, 1))
        pts.append((x + (x1 - x0) / n * .38, base - h * .35))
    pts += [(x1, base - 4), (x1 - 6, base + round_base * .6), ((x0 + x1) / 2, base + round_base)]
    return wobble(smooth(pts, True, 2), .4, seed)


def pentagon(x, y, r, rot=0.0, squash=1.0, tilt=0.0):
    out = []
    for k in range(5):
        a = math.radians(rot) - math.pi / 2 + k * math.tau / 5
        u, v = math.cos(a) * r, math.sin(a) * r * squash
        c, s = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
        out.append((x + u * c - v * s, y + u * s + v * c))
    return wobble(smooth([(p[0], p[1], 1) for p in out], True, 2), .3, int(x + y))


# ---------- the five stops: little characters with a face, standing on the map ----------
RIM = "#fff4d8"      # the paper edge round a cut-out
EDGE = 20            # their outer ink, thick enough to hold at 60 px


def cutout(a, polys, w=EDGE):
    """A paper edge, then the outer ink. Call it once, before anything else is drawn."""
    for p in polys:
        a.ink(p, w + 24, RIM, heavy=False)
    for p in polys:
        a.ink(p, w, heavy=False)


def shoe(x, y, side, pal):
    """A boot seen from the front, its toe out to the side."""
    return blob([(x - 20 * side, y - 34, 1), (x + 18 * side, y - 34, 1), (x + 28 * side, y - 14), (x + 52 * side, y - 4), (x + 50 * side, y + 16, 1),
                 (x - 24 * side, y + 16, 1)][::side], .5, int(x)), pal


def boots(a, pair):
    for q, pal in pair:
        a.fill(q, pal[1])
        a.fill(clip(q, half(0, 326, 0, True)), pal[0])
        a.fill(clip(q, half(0, 340, 0, False)), "#fff6dc")
        a.ink(q, MID_W, heavy=False)


# ---------- match: a ball with nothing better to do ----------
def match():
    a = new()
    x, y, r = 180, 166, 134
    feet = [shoe(130, 330, -1, SKY), shoe(230, 330, 1, SKY)]
    ball = ell(x, y, r, r, 0, 1, 3)
    cutout(a, [ball] + [q for q, _ in feet])
    boots(a, feet)
    a.fill(ball, BALL[1])
    a.fill(clip(ball, ell(x - 20, y - 24, r * .95, r * .95)), BALL[0])
    for ang, size in ((-90, .40), (-18, .36), (54, .36), (126, .36), (198, .36)):     # patches round the rim, the face stays clear
        c = (x + math.cos(math.radians(ang)) * r * .98, y + math.sin(math.radians(ang)) * r * .98)
        q = clip(pentagon(c[0], c[1], r * size, 0, .8, ang - 90), ball)
        if len(q) > 2:
            a.fill(q, PATCH[0])
            a.ink(q, THIN_W, heavy=False)
    for ang in (-54, 18, 90, 162, 234):
        u, v = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        line(a, [(x + u * r * .80, y + v * r * .80), (x + u * r * .98, y + v * r * .98)], MID_W * .8, INK, ends=(.4, 1))
    for s, k in ((-1, 1.0), (1, .92)):
        eye(a, x + s * 44, y - 6, 39 * k, 41 * k, (7, 5), 12, lid=.36, tilt=s * -6, skin="#aab0c8", w=MID_W * 1.1, seed=5 + s)
    line(a, smooth([(134, 226), (170, 240), (212, 234), (234, 212)], False, 3), MID_W * 1.8, INK, ends=(.5, .5))
    line(a, [(226, 206), (238, 212), (244, 222)], MID_W * 1.3, INK, ends=(.4, .4))
    a.ink(ball, MID_W, heavy=False)
    return a


# ---------- tough match: the ball nobody wants to meet ----------
RED_BALL = ("#e0392c", "#98201c", "#ff8068", "#5a0f0d")


def horn(x, y, side, k=1.0, seed=1):
    pts = [(x, y), (x + side * 42 * k, y - 16 * k), (x + side * 62 * k, y - 58 * k), (x + side * 44 * k, y - 102 * k)]
    h = Ribbon(pts, lambda t: (30 * k * (1 - t) ** .7 + 1.8, 30 * k * (1 - t) ** .7 + 1.8))
    return h, wobble(h.poly(120), .4, seed)


def brute(a, x, y, r, before=None, extra=()):
    k = r / 128
    horns = [horn(x + s * 78 * k, y - 84 * k, s, k, 5 + (s > 0)) for s in (-1, 1)]
    ball = ell(x, y, r, r * .97, 0, 1, 3)
    feet = [shoe(x - 50, 330, -1, PATCH), shoe(x + 50, 330, 1, PATCH)]
    cutout(a, [q for _, q in horns] + [ball] + [q for q, _ in feet] + list(extra))
    if before:
        before()
        for q in [q for _, q in horns] + [ball] + [q for q, _ in feet]:
            a.ink(q, EDGE * .8, heavy=False)
    boots(a, feet)
    for h, q in horns:
        a.fill(q, BONE[1])
        a.fill(h.region(0, 1, -1, .2), BONE[0])
        for t in (.3, .52):
            line(a, [h.P(t, -.95), h.P(t + .03, 0), h.P(t, .95)], MID_W * .7, BONE[3], ends=(.3, .3))
        a.ink(q, MID_W, heavy=False)
    a.fill(ball, RED_BALL[1])
    a.fill(clip(ball, ell(x - 18 * k, y - 22 * k, r * .95, r * .92)), RED_BALL[0])
    for ang in (-90, -8, 62, 118, 188):
        c = (x + math.cos(math.radians(ang)) * r * .98, y + math.sin(math.radians(ang)) * r * .96)
        q = clip(pentagon(c[0], c[1], r * .34, 0, .8, ang - 90), ball)
        if len(q) > 2:
            a.fill(q, "#2a1418")
    band(a, arc(x, y, r * .8, r * .78, 208, 240, 10), 13 * k, RED_BALL[2])
    for s in (-1, 1):
        ex, ey = x + s * 45 * k, y - 14 * k
        eye(a, ex, ey, 36 * k, 34 * k, (s * -9 * k, 7 * k), 10 * k, lid=.34, tilt=s * -24, skin=RED_BALL[1], white="#ffe14d", w=MID_W * 1.1, seed=7 + s)
        a.brush([(ex + s * 44 * k, ey - 46 * k), (ex + s * 8 * k, ey - 32 * k), (ex - s * 36 * k, ey - 4 * k)], 25 * k, INK, ends=(.5, .9))
    mo = wobble(smooth([(x - 78 * k, y + 40 * k, 1), (x - 30 * k, y + 34 * k), (x + 30 * k, y + 34 * k), (x + 78 * k, y + 40 * k, 1), (x + 60 * k, y + 84 * k),
                        (x, y + 98 * k), (x - 60 * k, y + 84 * k)], True, 2), .5, 9)
    teeth = row(x - 72 * k, x + 72 * k, y + 28 * k, y + 60 * k, 5, 3) + row(x - 56 * k, x + 56 * k, y + 104 * k, y + 78 * k, 4, 5)
    mouth(a, mo, teeth, None, "#3a0b10", enamel="#fff6dc", w=MID_W * 1.1, tw=THIN_W * 1.3)
    a.ink(ball, MID_W, heavy=False)


def elite():
    a = new()
    brute(a, 180, 180, 128)
    return a


# ---------- burning tough match ----------
def burning():
    a = new()
    big = blob([(56, 250), (22, 176), (44, 92), (66, 40, 1), (92, 86), (116, 34), (150, -36, 1), (186, 22), (212, 52), (238, -6, 1), (282, 58), (300, 96), (322, 60, 1), (340, 170), (304, 250)], .6, 4)
    mid = move(big, about=(180, 240), k=.84)
    core = move(big, about=(180, 240), k=.66)

    def fire():
        a.fill(big, FIRE[0])
        a.fill(mid, FIRE[1])
        a.fill(core, FIRE[2])
    brute(a, 180, 194, 116, fire, [big])
    return a


# ---------- village: a crooked house that has just woken up ----------
def village():
    a = new()
    wall = blob([(74, 168, 1), (290, 168, 1), (276, 336, 1), (88, 336, 1)], .8, 2)
    roof = blob([(22, 184, 1), (64, 112), (112, 44), (150, 14, 1), (196, 34), (270, 96), (340, 172, 1), (300, 190), (180, 184), (60, 196)], .8, 3)
    chim = blob([(236, 26, 1), (282, 22, 1), (286, 110, 1), (240, 100, 1)], .5, 4)
    cutout(a, [chim, wall, roof])
    lit(a, chim, TILE, half(262, 0, 90, False))
    band(a, [(238, 42), (284, 39)], 12, TILE[3], ends=(1, 1))
    lit(a, wall, WALL, half(230, 0, 96, False))
    for s, x in ((-1, 132), (1, 230)):              # the windows are its eyes
        w = blob([(x - 34, 206, 1), (x + 34, 206, 1), (x + 33, 266, 1), (x - 33, 266, 1)], .6, 11 + s)
        a.fill(w, LAMP[0])
        a.fill(clip(w, half(0, 250, 0, False)), LAMP[1])
        a.fill(ell(x + 6, 242, 12, 14), INK)
        lid = clip(w, half(x, 226, s * 7, True))
        a.fill(lid, SLATE[0])
        line(a, [(x - 34, 226 - s * 4), (x + 34, 226 + s * 4)], MID_W, INK, ends=(1, 1))
        a.ink(w, MID_W * 1.1, heavy=False)
    door = blob([(152, 336, 1), (154, 300), (182, 280), (210, 300), (212, 336, 1)], .5, 12)
    a.fill(door, "#4a1226")
    a.fill(clip(door, ell(184, 344, 24, 18)), "#f2768b")
    a.ink(door, MID_W * 1.1, heavy=False)
    a.ink(wall, MID_W, heavy=False)
    a.fill(roof, TILE[1])
    a.fill(clip(roof, ell(130, 90, 150, 104)), TILE[0])
    for pts in ([(104, 78), (128, 92), (150, 78), (174, 92), (198, 78), (222, 90)], [(70, 128), (96, 142), (122, 128), (150, 142), (178, 128), (206, 142), (234, 128), (262, 140)]):
        line(a, smooth(pts, False, 3), MID_W * .8, TILE[3], ends=(.4, .4))
    band(a, [(66, 160), (98, 104), (140, 44)], 11, TILE[2])
    a.ink(roof, MID_W, heavy=False)
    return a


# ---------- mystery tent: somebody is looking out ----------
def tent():
    a = new()
    walls = blob([(62, 166, 1), (298, 166, 1), (322, 338, 1), (38, 338, 1)], .8, 2)
    pts = [(180, 74, 1), (262, 122), (344, 160, 1)]
    for j in range(5, -1, -1):
        x = 16 + j * 54.6
        pts += [(x + 27, 214), (x, 172, 1)]
    pts += [(98, 122)]
    roof = wobble(smooth(pts, True, 2), .5, 3)
    hook = smooth([(150, 26), (158, 4), (184, -6), (208, 6), (208, 28), (190, 42), (182, 58)], False, 2)      # a gold question mark on top
    qm = Ribbon(hook, lambda t: (13, 13))
    mark = wobble(qm.poly(120), .3, 5)
    cutout(a, [walls, roof, mark, ell(181, 80, 14)])
    a.fill(walls, CREAM[1])
    for j in (-1, 1):
        x = 180 + j * 88
        a.fill(clip(walls, [(x - 20, 150), (x + 20, 150), (x + j * 10 + 25, 345), (x + j * 10 - 25, 345)]), PURPLE[1])
    dark = blob([(180, 170, 1), (236, 200), (266, 338, 1), (94, 338, 1), (124, 200)], .5, 6)
    a.fill(dark, "#1d1030")
    for s in (-1, 1):
        ex = 180 + s * 33
        eye(a, ex, 258, 30, 32, (s * -4, 3), 12, lid=.16, tilt=s * -14, skin="#3d2457", white="#ffe95c", w=MID_W * .8, seed=8 + s)
    for s in (-1, 1):                               # fingers holding the cloth aside
        flap = blob([(180 + s * 50, 190, 1), (180 + s * 82, 338, 1), (180 + s * 112, 338, 1), (180 + s * 76, 196, 1)][::s], .5, 9 + s)
        a.fill(flap, PURPLE[0])
        a.ink(flap, MID_W, heavy=False)
    for y in (292, 308, 324):
        q = ell(258, y, 15, 9, -8)
        a.fill(q, MOSS[0])
        a.ink(q, MID_W * .8, heavy=False)
    a.ink(walls, MID_W, heavy=False)
    a.fill(roof, CREAM[0])
    for j in (-2, 0, 2):
        x = 180 + j * 56
        a.fill(clip(roof, [(180, 70), (x - 30, 230), (x + 30, 230)]), PURPLE[0])
    a.fill(clip(clip(roof, half(0, 178, 0, False)), half(0, 400, 0, True)), "#c9a5dd")
    for j in (-2, 0, 2):
        x = 180 + j * 56
        a.fill(clip(clip(roof, half(0, 178, 0, False)), [(180, 70), (x - 30, 230), (x + 30, 230)]), PURPLE[1])
    band(a, [(74, 148), (122, 124), (158, 98)], 9, "#ffffff")
    a.ink(roof, MID_W, heavy=False)
    a.fill(mark, GOLD[0])
    band(a, [qm.P(t, -.4) for t in (.1, .3, .5)], 6, GOLD[2])
    a.ink(mark, MID_W, heavy=False)
    dot = ell(181, 80, 14)
    a.fill(dot, GOLD[0])
    a.ink(dot, MID_W, heavy=False)
    return a


# ---------- physio: a first aid bag that has a fever itself ----------
BAG = ("#43c59a", "#23836a", "#8cf0cb", "#155644")


def physio():
    a = new()
    body = blob([(38, 124), (70, 98), (180, 92), (290, 98), (322, 124), (332, 240), (316, 322), (180, 334), (44, 322), (28, 240)], .8, 2)
    handle = Ribbon([(116, 104), (118, 48), (180, 30), (242, 48), (244, 104)], lambda t: (15, 15))
    hp = wobble(handle.poly(120), .4, 4)
    stick = Ribbon([(214, 276), (300, 236), (346, 214)], lambda t: (11, 11))
    sp = wobble(stick.poly(80), .3, 6)
    cutout(a, [hp, body, sp])
    a.fill(hp, WOOD[0])
    band(a, [handle.P(t, -.4) for t in (.2, .4, .6)], 7, WOOD[2])
    a.ink(hp, MID_W, heavy=False)
    a.fill(body, BAG[1])
    a.fill(clip(body, ell(158, 186, 160, 132)), BAG[0])
    band(a, [(50, 214), (50, 160), (72, 122)], 12, BAG[2])
    cr = blob([(156, 104, 1), (204, 104, 1), (204, 136, 1), (236, 136, 1), (236, 180, 1), (204, 180, 1), (204, 212, 1), (156, 212, 1), (156, 180, 1), (124, 180, 1),
               (124, 136, 1), (156, 136, 1)], .5, 5)
    a.fill(cr, "#ffffff")
    a.ink(cr, MID_W * 1.1, heavy=False)
    for s in (-1, 1):
        eye(a, 180 + s * 88, 200, 35, 37, (s * -4, 3), 10, lid=.30, tilt=s * 16, skin=BAG[1], w=MID_W * 1.1, seed=3 + s)
    for x in (72, 290):
        a.fill(ell(x, 262, 20, 11), "#ff8f8a")
    line(a, smooth([(136, 280), (160, 264), (184, 276), (222, 268)], False, 3), MID_W * 1.8, INK, ends=(.5, .8))
    a.fill(sp, "#ffffff")
    a.fill(stick.region(.42, 1, -.45, .45), RUBY[0])
    a.ink(sp, MID_W, heavy=False)
    a.ink(body, MID_W, heavy=False)
    a.fill(sp, "#ffffff")
    a.fill(stick.region(.42, .94, -.5, .5), RUBY[0])
    a.ink(sp, MID_W, heavy=False)
    return a


# ---------- chest ----------
def chest():
    a = new()
    body = blob([(46, 176, 1), (314, 176, 1), (306, 318, 1), (54, 318, 1)], .5, 2)
    lid_pts = [(40, 180, 1)] + [(180 + 140 * math.cos(t), 182 - 104 * math.sin(t)) for t in [math.pi * (1 - i / 16) for i in range(1, 16)]] + [(320, 180, 1)]
    lid = wobble(smooth(lid_pts, True, 2), .5, 3)
    cutout(a, [body, lid])
    lit(a, body, WOOD, half(250, 0, 96, False))
    for y in (222, 268):
        line(a, [(58, y), (180, y + 2), (300, y)], MID_W * .6, WOOD[3], ends=(.3, .3))
    line(a, [(140, 236), (150, 250)], THIN_W, WOOD[3])
    lit(a, lid, WOOD, ell(150, 120, 140, 70), 0)
    a.fill(clip(lid, half(0, 128, 0, True)), WOOD[2])
    for y in (112, 148):
        line(a, arc(180, 182, 134, 182 - y, 200, 340, 20), MID_W * .6, WOOD[3], ends=(.3, .3))
    a.ink(lid, MID_W, heavy=False)
    a.ink(body, MID_W, heavy=False)
    # gold: straps over lid and body, the trim on the lid's edge, the lock
    for x in (92, 268):
        s = blob([(x - 15, 74 + abs(x - 180) * .35, 1), (x + 15, 74 + abs(x - 180) * .35, 1), (x + 15, 320, 1), (x - 15, 320, 1)], .3, x)
        s = clip(s, lid + body) if False else s
        strap = clip(s, [(0, 0), (360, 0), (360, 360), (0, 360)])
        strap = [p for p in strap]
        top = clip(strap, lid)
        bot = clip(strap, [(0, 176), (360, 176), (360, 320), (0, 320)])
        for part in (top, bot):
            if len(part) > 2:
                a.fill(part, GOLD[1])
                a.fill(clip(part, half(x + 2, 0, 90, False)), GOLD[0])
                a.ink(part, MID_W * .8, heavy=False)
        for y in (200, 290):
            a.fill(ell(x, y, 4.5), GOLD[3])
    trim = blob([(36, 168, 1), (324, 168, 1), (324, 194, 1), (36, 194, 1)], .4, 7)
    a.fill(trim, GOLD[1])
    a.fill(clip(trim, half(0, 178, 0, True)), GOLD[0])
    band(a, [(50, 174), (310, 174)], 4, GOLD[2])
    a.ink(trim, MID_W, heavy=False)
    lock = blob([(152, 172, 1), (208, 172, 1), (208, 238), (180, 252, 1), (152, 238)], .4, 8)
    a.fill(lock, GOLD[1])
    a.fill(clip(lock, half(186, 0, 90, False)), GOLD[0])
    a.ink(lock, MID_W, heavy=False)
    a.fill(ell(180, 202, 9), INK)
    a.fill(wobble([(176, 204), (184, 204), (187, 228), (173, 228)], .2, 9), INK)
    glint(a, 70, 96, 16)
    glint(a, 162, 182, 8)
    return a


# ---------- derby: a split shield with a lightning bolt, two scarves crossed behind ----------
def derby():
    a = new()
    scarves = []
    for s, pal, seed in ((-1, RUBY, 1), (1, SKY, 2)):
        rb = Ribbon([(180 - s * 120, 40), (180, 180), (180 + s * 140, 330)], lambda t: (24, 24))
        scarves.append((rb, wobble(rb.poly(160), .4, seed), pal))
    sh_pts = [(84, 70, 1), (180, 52), (276, 70, 1), (282, 170), (250, 260), (180, 318, 1), (110, 260), (78, 170)]
    shield = wobble(smooth(sh_pts, True, 2), .5, 3)
    bolt = wobble([(206, 70), (140, 190), (180, 186), (150, 296), (226, 160), (186, 166), (222, 70)], .4, 4)
    outline(a, [p for _, p, _ in scarves] + [shield])
    for rb, p, pal in scarves:
        a.fill(p, pal[0])
        a.fill(rb.region(0, 1, .1, 1), pal[1])
        for t in (.08, .16, .84, .92):
            a.fill(rb.region(t - .025, t + .025, -1, 1), CREAM[0])
        band(a, [rb.P(t, -.5) for t in (.05, .2, .35)], 5, pal[2])
        band(a, [rb.P(t, -.5) for t in (.7, .85, .97)], 5, pal[2])
        for t in (0.0, 1.0):   # fringe
            for u in (-.6, 0, .6):
                (x, y), (tx, ty) = rb.at(t)
                q = rb.P(t, u)
                d = -1 if t == 0 else 1
                line(a, [q, (q[0] + tx * 16 * d, q[1] + ty * 16 * d)], THIN_W * 1.3, CREAM[3], ends=(.8, .3))
        a.ink(p, MID_W, heavy=False)
    # the shield: home red on the left, away blue on the right, a gold rim
    a.fill(shield, RUBY[1])
    a.fill(clip(shield, half(180, 0, 90, False)), SKY[1])
    a.fill(clip(clip(shield, half(180, 0, 90, True)), ell(140, 140, 110, 130)), RUBY[0])
    a.fill(clip(clip(shield, half(180, 0, 90, False)), ell(210, 140, 80, 120)), SKY[0])
    inner = move(shield, about=(180, 180), k=.82)
    rim = shield
    a.ink(rim, 18, GOLD[3], heavy=False)
    a.ink(rim, 12, GOLD[0], heavy=False)
    a.ink(inner, THIN_W, GOLD[3], heavy=False)
    band(a, [(100, 110), (98, 170), (114, 230)], 8, "#ff8f7a")
    # the bolt
    a.ink(bolt, OUT_W * .8, heavy=False)
    a.fill(bolt, GOLD[0])
    a.fill(clip(bolt, half(0, 180, -60, False)), GOLD[1])
    band(a, [(200, 82), (160, 172)], 5, "#fff6c0")
    a.ink(shield, MID_W, heavy=False)
    return a


# ---------- the final: the Gull Harbour Crew crest ----------
def final():
    a = new()
    wings = []
    for s in (-1, 1):
        w = [(180 + s * 60, 120), (180 + s * 120, 60), (180 + s * 170, 20, 1), (180 + s * 162, 80), (180 + s * 176, 96, 1),
             (180 + s * 148, 120), (180 + s * 166, 140, 1), (180 + s * 132, 156), (180 + s * 146, 178, 1), (180 + s * 96, 186)]
        wings.append(wobble(smooth(w if s > 0 else w[::-1], True, 2), .5, 3 + s))
    sh_pts = [(92, 96, 1), (180, 80), (268, 96, 1), (274, 196), (246, 276), (180, 330, 1), (114, 276), (86, 196)]
    shield = wobble(smooth(sh_pts, True, 2), .5, 5)
    crown = wobble([(136, 92), (142, 44), (160, 68), (180, 30), (200, 68), (218, 44), (224, 92)], .4, 6)
    banner = wobble(smooth([(40, 250, 1), (320, 250, 1), (306, 272), (320, 296, 1), (40, 296, 1), (54, 272)], True, 2), .4, 7)
    outline(a, wings + [shield, crown, banner])
    for s, w in zip((-1, 1), wings):
        a.fill(w, "#d3daea")
        a.fill(clip(w, half(0, 120, 0, True)), "#f6f8fc")
        for k, (x, y) in enumerate(((158, 82), (146, 120), (130, 150))):
            line(a, [(180 + s * 70, y + 30), (180 + s * x, y)], THIN_W * 1.1, "#8b95ae", ends=(.6, .2))
        a.fill(clip(w, [(180 + s * 150, 0), (180 + s * 400, 0), (180 + s * 400, 60), (180 + s * 150, 40)][::s]), "#4e5670")
        a.ink(w, MID_W, heavy=False)
    # the shield: harbour navy, sea waves at the foot, a gold rim
    a.fill(shield, NAVY[1])
    a.fill(clip(shield, ell(150, 150, 130, 150)), NAVY[0])
    sea = clip(shield, half(0, 252, 0, False))
    a.fill(sea, "#2a7fb4")
    for y in (262, 288):
        line(a, [(100 + j * 20, y + (6 if j % 2 else 0)) for j in range(9)], THIN_W * 1.2, "#8cd0ff", ends=(.3, .3))
    a.ink(shield, 20, GOLD[3], heavy=False)
    a.ink(shield, 13, GOLD[0], heavy=False)
    band(a, [(98, 120), (96, 190), (112, 240)], 6, GOLD[2])
    # the anchor: ink then bone on top, so it reads as a solid shape
    anchor = [[(180, 130), (180, 250)], [(146, 152), (214, 152)]]
    hook = arc(180, 206, 56, 48, 20, 160, 24)
    for w, col in ((24, INK), (13, CREAM[0])):
        for seg in anchor:
            a.brush(seg, w, col, ends=(1, 1), amp=.1)
        a.brush(hook, w, col, ends=(1, 1), amp=.1)
    for s in (-1, 1):
        tip = (180 + s * 53, 222)
        barb = [(tip[0] + s * 14, tip[1] - 24), (tip[0] + s * 16, tip[1] + 8), (tip[0] - s * 12, tip[1] - 2)]
        a.ink(barb, MID_W * 1.4, heavy=False)
        a.fill(barb, CREAM[0])
    ring = ell(180, 116, 16, 16)
    a.ink(ring, 22, heavy=False)
    a.ink(ring, 10, CREAM[0], heavy=False)
    line(a, [(174, 140), (174, 240)], THIN_W * 1.4, CREAM[3])
    # the crown
    a.fill(crown, GOLD[1])
    a.fill(clip(crown, half(176, 0, 90, True)), GOLD[0])
    for x, y in ((142, 44), (180, 30), (218, 44)):
        a.fill(ell(x, y, 8), RUBY[0])
        a.ink(ell(x, y, 8), THIN_W, heavy=False)
    a.ink(crown, MID_W, heavy=False)
    # the banner
    a.fill(banner, RUBY[0])
    a.fill(clip(banner, half(0, 280, 0, False)), RUBY[1])
    for x in (96, 140, 180, 220, 264):
        a.fill(star(x, 273, 9, 0, 5, .45), GOLD[0])
    a.ink(banner, MID_W, heavy=False)
    return a


# ---------- the tick stamped on a node you have been to ----------
def tick():
    a = new()
    pts = [(70, 190), (130, 250), (160, 290), (220, 170), (300, 70)]
    a.brush(smooth(pts, False, 2), 70, CREAM[0], ends=(.7, .3), amp=.5)
    a.brush(smooth(pts, False, 2), 46, "#8e231e", ends=(.6, .2), amp=.8)
    a.brush(smooth(pts[:3], False, 2), 12, "#c8473a", ends=(.3, .3), amp=.3)
    return a


ICONS = {"match": match, "elite": elite, "burning": burning, "village": village, "tent": tent,
         "physio": physio, "chest": chest, "derby": derby, "final": final, "tick": tick}


def build(out, ids=None):
    os.makedirs(out, exist_ok=True)
    for id_, f in ICONS.items():
        if ids and id_ not in ids:
            continue
        a = f()
        a.out = [r for r in a.out if '"#00000000"' not in r]
        fit(a)
        a.save(os.path.join(out, id_ + ".svg"))
        print("drew", id_)


if __name__ == "__main__":
    args = sys.argv[1:]
    out = args.pop(0) if args and not args[0] in ICONS else os.path.join(ROOT, "eleven-godot", "map", "icons")
    build(out, args)
