"""Season map node icons, in the same Oddballs ink as the relic icons (tools/relics/icons.py):
one thick line round the outer silhouette, medium lines where parts overlap, thin lines for
detail, flat colour with one shade and one light band. Plain paths only: no filters, masks,
text or images, so Godot's ThorVG draws them as they are.

    python tools/map/map_icons.py [OUT_DIR] [id ...]

OUT_DIR defaults to eleven-godot/map/icons. They are drawn on a 360 px canvas and shown on the
map at 40-56 px, so every part is big and the silhouettes are simple.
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


def football(a, x, y, r, pal=BALL, patch=PATCH, rot=-8, face=False, seam=INK):
    """A ball with its patches. Its outline is drawn by the caller. face=True leaves the middle
    clear for a face."""
    ball = ell(x, y, r, r, 0, .6, 3)
    a.fill(ball, pal[1])
    a.fill(clip(ball, ell(x - r * .16, y - r * .18, r * .92, r * .9)), pal[0])
    patches = []
    if not face:
        patches.append(pentagon(x - r * .05, y - r * .04, r * .3, rot))
    for k in range(5):
        ang = math.radians(rot) - math.pi / 2 + k * math.tau / 5 + math.pi / 5
        d = r * .9
        cx, cy = x - r * .05 + math.cos(ang) * d, y - r * .04 + math.sin(ang) * d
        if face and math.sin(ang) > -.6:
            continue
        # patches near the rim are seen side on: flattened along the radius, a corner inwards
        patches.append(pentagon(cx, cy, r * .36, 0, .58, math.degrees(ang) - 90))
    for k in range(5):     # seams from the middle patch out
        ang = math.radians(rot) - math.pi / 2 + k * math.tau / 5
        if face:
            break
        p0 = (x - r * .05 + math.cos(ang) * r * .3, y - r * .04 + math.sin(ang) * r * .3)
        p1 = (x - r * .05 + math.cos(ang) * r * .97, y - r * .04 + math.sin(ang) * r * .97)
        line(a, [p0, p1], THIN_W * 1.3, seam, ends=(.6, .6))
    for p in patches:
        q = clip(p, ell(x, y, r - 1, r - 1))
        if len(q) > 2:
            a.fill(q, patch[0])
            a.fill(clip(q, ell(x + r * .3, y + r * .35, r * .95)), patch[1])
            a.ink(q, THIN_W * 1.1, heavy=False)
    # the light: a broad band up and left, and a glint
    band(a, arc(x, y, r * .78, r * .78, 200, 250, 12), r * .14, pal[2])
    glint(a, x - r * .5, y - r * .52, r * .17)
    # the shade along the lower right rim
    line(a, arc(x, y, r * .9, r * .9, 10, 110, 20), THIN_W * 1.4, pal[3], ends=(.2, .2))
    return ball


# ---------- match ----------
def match():
    a = new()
    bx, by, br = 180, 160, 118
    back = tufts(40, 320, 300, 60, 120, 15, 4)
    front = [tufts(64, 156, 322, 40, 70, 6, 7, 10), tufts(204, 300, 324, 38, 66, 6, 9, 10)]
    ball = ell(bx, by, br, br, 0, .6, 3)
    outline(a, [back, ball] + front)
    a.fill(back, GRASS[1])
    a.fill(clip(back, half(0, 268, 0, True)), GRASS[0])
    for x in (80, 120, 250, 290):
        line(a, [(x, 296), (x + 4, 262)], THIN_W, GRASS[3], ends=(.2, .8))
    a.ink(back, MID_W, heavy=False)
    a.fill(ell(bx + 6, by + br - 6, br * .8, 18), GRASS[3])   # the ball's shadow on the grass
    football(a, bx, by, br)
    a.ink(ball, MID_W, heavy=False)
    for i, f in enumerate(front):
        a.fill(f, GRASS[0])
        a.fill(clip(f, half(0, 318, 0, False)), GRASS[1])
        a.ink(f, MID_W, heavy=False)
    band(a, [(92, 300), (100, 286)], 5, GRASS[2])
    band(a, [(226, 300), (232, 288)], 5, GRASS[2])
    return a


# ---------- tough match: a snarling ball with horns ----------
def horn(x, y, side, k=1.0, seed=1):
    pts = [(x, y), (x + side * 26 * k, y - 34 * k), (x + side * 30 * k, y - 78 * k), (x + side * 8 * k, y - 112 * k)]
    h = Ribbon(pts, lambda t: (27 * k * (1 - t) ** .8 + 1.8, 27 * k * (1 - t) ** .8 + 1.8))
    return h, wobble(h.poly(120), .4, seed)


RED_BALL = ("#c9322a", "#851b17", "#ff7a62", "#4d0d0b")
EVIL = ("#2a1418", "#120708", "#5a2a30")


def brute(a, x, y, r, extra_outline=()):
    """The snarling ball: red and black, bone horns, yellow eyes, teeth."""
    horns = [horn(x + s * r * .5, y - r * .72, s, r / 112, 5 + (s > 0)) for s in (-1, 1)]
    ball = ell(x, y, r, r, 0, .6, 3)
    outline(a, [p for _, p in horns] + [ball] + list(extra_outline))
    for h, p in horns:
        a.fill(p, BONE[1])
        a.fill(h.region(0, 1, -1, .25), BONE[0])
        band(a, [h.P(t, -.45) for t in (.15, .4, .65)], 6 * r / 112, BONE[2])
        for t in (.25, .45, .62):      # ridges round the horn
            line(a, [h.P(t, -.95), h.P(t + .03, 0), h.P(t, .95)], THIN_W * 1.1, BONE[3], ends=(.3, .3))
        a.ink(p, MID_W, heavy=False)
    football(a, x, y, r, RED_BALL, EVIL, face=True, seam=EVIL[1])
    # the face: angry brows over yellow eyes, a wide snarl with teeth
    k = r / 112
    for s in (-1, 1):
        ex, ey = x + s * 40 * k, y - 8 * k
        eye(a, ex, ey, 25 * k, 22 * k, (s * -5 * k, 4 * k), 7 * k, lid=.42, tilt=s * -22, skin=RED_BALL[0],
            white="#ffe14d", w=MID_W, seed=7 + s)
        a.brush([(ex - s * 32 * k, ey - 34 * k), (ex - s * 6 * k, ey - 26 * k), (ex + s * 22 * k, ey - 12 * k)], 15 * k, INK, ends=(.5, .8))
    mo = wobble(smooth([(x - 58 * k, y + 32 * k, 1), (x, y + 44 * k), (x + 58 * k, y + 32 * k, 1), (x + 40 * k, y + 74 * k),
                        (x, y + 82 * k), (x - 40 * k, y + 74 * k)], True, 2), .4, 9)
    teeth = row(x - 60 * k, x + 60 * k, y + 30 * k, y + 52 * k, 6, 3) + row(x - 44 * k, x + 44 * k, y + 86 * k, y + 66 * k, 4, 5)
    teeth = [[(px, py + (0 if py < y + 60 * k else 0)) for px, py in t] for t in teeth]
    mouth(a, mo, teeth, None, "#3a0b10", enamel="#fff6dc", w=MID_W, tw=THIN_W * 1.1)
    a.ink(ball, MID_W, heavy=False)
    # a vein of light on the brow
    band(a, arc(x, y, r * .8, r * .8, 205, 245, 10), r * .1, RED_BALL[2])
    return ball


def elite():
    a = new()
    brute(a, 180, 200, 112)
    return a


# ---------- burning tough match ----------
def fire_shape(x, y, k, seed, lean=0.0):
    return move(flame(x, y, k), rot=lean, about=(x, y))


def burning():
    a = new()
    big = fire_shape(180, 330, 7.2, 1)
    side = [fire_shape(70, 320, 3.6, 2, -24), fire_shape(292, 320, 3.4, 3, 22)]
    outline(a, [big] + side)
    for f in side + [big]:
        a.fill(f, FIRE[0])
    a.fill(fire_shape(180, 326, 5.6, 4), FIRE[1])
    for x, l, kk in ((80, -24, 2.6), (284, 22, 2.4)):
        a.fill(fire_shape(x, 318, kk, 5, l), FIRE[1])
    a.fill(fire_shape(180, 322, 3.8, 6), FIRE[2])
    for f in side + [big]:
        a.ink(f, MID_W, FIRE[3], heavy=False)
    brute(a, 180, 228, 98)
    # sparks
    for x, y, r in ((46, 120, 10), (318, 96, 12), (300, 196, 7), (60, 212, 7)):
        s = star(x, y, r, 12, 4, .38)
        a.ink(s, OUT_W * .45, heavy=False)
        a.fill(s, FIRE[2])
    return a


# ---------- village ----------
def village():
    a = new()
    # house A at the back left, with the flag; shop B in front on the right
    wa = blob([(58, 176, 1), (196, 176, 1), (196, 312, 1), (58, 312, 1)], .5, 2)
    ra = blob([(36, 184, 1), (127, 92, 1), (218, 184, 1)], .5, 3)
    chim = blob([(156, 96, 1), (182, 96, 1), (182, 150, 1), (156, 150, 1)], .4, 4)
    wb = blob([(168, 214, 1), (318, 214, 1), (318, 322, 1), (168, 322, 1)], .5, 5)
    rb = blob([(150, 222, 1), (243, 148, 1), (336, 222, 1)], .5, 6)
    pole = Ribbon([(127, 96), (127, 10)], lambda t: (4.5, 4.5))
    pp = wobble(pole.poly(40), .2, 7)
    flag = wobble(smooth([(131, 14, 1), (178, 20), (214, 36, 1), (176, 48), (131, 58, 1)], True, 2), .4, 8)
    ground = wobble(ell(186, 322, 160, 16), .6, 9)
    outline(a, [ground, chim, wa, ra, wb, rb, pp, flag])
    a.fill(ground, GRASS[1])
    a.fill(clip(ground, half(0, 318, 0, True)), GRASS[0])
    a.ink(ground, MID_W, heavy=False)
    # the chimney with a puff of smoke
    lit(a, chim, TILE, half(170, 0, 90, False), MID_W * .8)
    a.fill(blob([(150, 92, 1), (188, 92, 1), (188, 104, 1), (150, 104, 1)], .3, 10), TILE[3])
    # house A
    lit(a, wa, WALL, half(160, 0, 96, False))
    win = blob([(84, 208, 1), (128, 208, 1), (128, 252, 1), (84, 252, 1)], .3, 11)
    a.fill(win, LAMP[1])
    a.fill(clip(win, ell(100, 222, 26)), LAMP[0])
    line(a, [(106, 208), (106, 252)], MID_W * .7)
    line(a, [(84, 230), (128, 230)], MID_W * .7)
    a.ink(win, MID_W * .8, heavy=False)
    for y in (272, 292):      # timber planks
        line(a, [(66, y), (110, y + 1), (156, y)], THIN_W, WALL[3], ends=(.2, .6))
    lit(a, ra, TILE, half(127, 0, 70, False))
    for k, y in enumerate((128, 152, 172)):     # rows of roof tiles
        w = (y - 92) / 92 * 86
        pts = [(127 - w + 10, y)] + [(127 - w + 10 + j * 14, y + (5 if j % 2 else 0)) for j in range(1, int(2 * w / 14))]
        line(a, pts, THIN_W, TILE[3], ends=(.3, .3))
    band(a, [(64, 172), (96, 140), (120, 110)], 7, TILE[2])
    a.ink(ra, MID_W, heavy=False)
    # the flag
    a.fill(pp, TIN[1])
    band(a, [pole.P(t, -.4) for t in (.1, .9)], 2.2, TIN[2])
    a.ink(pp, MID_W * .7, heavy=False)
    a.fill(flag, RUBY[0])
    a.fill(clip(flag, half(0, 40, 6, False)), RUBY[1])
    a.fill(clip(flag, [(150, 0), (166, 0), (166, 80), (150, 80)]), GOLD[0])
    a.ink(flag, MID_W, heavy=False)
    a.fill(ell(127, 10, 7), GOLD[0])
    a.ink(ell(127, 10, 7), THIN_W, heavy=False)
    # shop B: slate roof, a striped awning, a door and a window
    lit(a, wb, WALL, half(276, 0, 96, False))
    door = blob([(258, 252, 1), (296, 252, 1), (296, 322, 1), (258, 322, 1)], .3, 12)
    lit(a, door, WOOD, half(272, 0, 90, False), MID_W * .8)
    a.fill(ell(288, 290, 4), GOLD[0])
    shop = blob([(184, 262, 1), (240, 262, 1), (240, 300, 1), (184, 300, 1)], .3, 13)
    a.fill(shop, LAMP[1])
    a.fill(clip(shop, ell(200, 272, 28)), LAMP[0])
    a.fill(ell(212, 296, 16, 8), RUBY[0])     # apples in the window
    a.fill(ell(206, 292, 5, 3), RUBY[2])
    a.ink(shop, MID_W * .8, heavy=False)
    lit(a, rb, SLATE, half(243, 0, 70, False))
    for y in (190, 208):
        line(a, [(243 - (y - 148) * 1.1 + 8, y), (243 + (y - 148) * 1.1 - 8, y)], THIN_W, SLATE[3], ends=(.3, .3))
    band(a, [(176, 214), (208, 186), (232, 166)], 6, SLATE[2])
    a.ink(rb, MID_W, heavy=False)
    # the awning: red and cream stripes with a scalloped hem
    aw_pts = [(170, 226, 1), (316, 226, 1), (322, 252, 1)]
    for j in range(6, -1, -1):
        x = 172 + j * 24
        aw_pts.append((x + 24, 252))
        aw_pts.append((x + 12, 262))
    aw_pts[-1] = (176, 262)
    aw_pts.append((164, 252, 1))
    aw = wobble(smooth(aw_pts, True, 2), .3, 14)
    a.fill(aw, CREAM[0])
    for j in range(0, 7, 2):
        a.fill(clip(aw, [(170 + j * 22, 200), (192 + j * 22, 200), (196 + j * 22, 280), (174 + j * 22, 280)]), RUBY[0])
    a.fill(clip(aw, half(0, 248, 0, False)), "#00000000")
    a.ink(aw, MID_W, heavy=False)
    return a


# ---------- mystery tent ----------
def tent():
    a = new()
    apex = (180, 86)
    walls = blob([(64, 188, 1), (296, 188, 1), (304, 310, 1), (56, 310, 1)], .5, 2)
    pts = [(apex[0], apex[1], 1), (330, 190, 1)]
    for j in range(8, -1, -1):              # scalloped hem
        x = 34 + j * 33
        pts.append((x + 16, 214))
        pts.append((x, 192, 1))
    roof = wobble(smooth(pts, True, 2), .4, 3)
    pole = Ribbon([(180, 92), (180, 12)], lambda t: (4, 4))
    pp = wobble(pole.poly(40), .2, 4)
    flag = wobble(smooth([(184, 14, 1), (250, 24), (300, 44, 1), (250, 62), (184, 72, 1)], True, 2), .4, 5)
    outline(a, [walls, roof, pp, flag])
    # walls: stripes, a dark doorway with its flaps tied back
    a.fill(walls, CREAM[1])
    for j in range(-3, 4):
        if j % 2 == 0:
            x = 180 + j * 34
            a.fill(clip(walls, [(x - 17, 180), (x + 17, 180), (x + 17 * 1.08, 320), (x - 17 * 1.08, 320)]), PURPLE[1])
    a.fill(clip(walls, half(0, 210, 0, True)), "#00000000")
    door = wobble(smooth([(180, 206, 1), (226, 312, 1), (134, 312, 1)], True, 2), .3, 6)
    a.fill(door, "#2b1840")
    a.fill(clip(door, half(0, 280, 0, False)), "#3d2457")
    for s in (-1, 1):
        flap = wobble(smooth([(180, 206, 1), (180 + s * 50, 312, 1), (180 + s * 34, 312), (180 + s * 22, 262)], True, 2), .3, 7 + s)
        a.fill(flap, PURPLE[0])
        a.ink(flap, MID_W * .7, heavy=False)
    a.fill(ell(180, 240, 9, 9), GOLD[0])
    a.ink(ell(180, 240, 9, 9), THIN_W, heavy=False)
    band(a, [(74, 220), (70, 290)], 6, CREAM[2])
    a.ink(walls, MID_W, heavy=False)
    # the roof: purple and cream stripes fanning from the top
    a.fill(roof, CREAM[0])
    for j in range(-4, 5):
        if j % 2 == 0:
            x = 180 + j * 36
            a.fill(clip(roof, [apex, (x - 18, 240), (x + 18, 240)]), PURPLE[0])
    a.fill(clip(roof, [(apex[0] + 40, 0), (400, 0), (400, 260), (apex[0] + 150, 260)]), "#7a4aab")
    for j in range(-4, 5):
        x = 180 + j * 36 + 18
        line(a, [(apex[0] + (x - apex[0]) * .25, apex[1] + 26), (x, 200)], THIN_W * .9, PURPLE[3], ends=(.1, .6))
    band(a, [(110, 170), (140, 132), (164, 104)], 8, "#ffffff")
    a.ink(roof, MID_W, heavy=False)
    # the pole and the pennant with its question mark
    a.fill(pp, GOLD[1])
    a.ink(pp, MID_W * .7, heavy=False)
    a.fill(flag, GOLD[0])
    a.fill(clip(flag, half(0, 52, 4, False)), GOLD[1])
    a.ink(flag, MID_W, heavy=False)
    q = [(222, 32), (230, 24), (242, 25), (246, 34), (240, 42), (234, 46), (234, 52)]
    a.brush(smooth(q, False, 2), 12, INK, ends=(.9, .9), amp=.1)
    a.fill(ell(234, 63, 6.5), INK)
    a.fill(ell(180, 12, 9), GOLD[0])
    a.ink(ell(180, 12, 9), THIN_W, heavy=False)
    return a


# ---------- physio ----------
def physio():
    a = new()
    body = blob([(52, 140, 1), (308, 140, 1), (322, 314, 1), (38, 314, 1)], .6, 2)
    lid = blob([(46, 132, 1), (314, 132, 1), (318, 176, 1), (42, 176, 1)], .5, 3)
    handle = Ribbon([(124, 136), (126, 82), (180, 64), (234, 82), (236, 136)], lambda t: (12, 12))
    hp = wobble(handle.poly(120), .3, 4)
    outline(a, [hp, body, lid])
    a.fill(hp, "#8a5a33")
    band(a, [handle.P(t, -.45) for t in (.15, .35, .55, .75)], 5, "#c48a58")
    a.ink(hp, MID_W, heavy=False)
    lit(a, body, ("#ffffff", "#c9d0e2"), half(250, 0, 96, False))
    band(a, [(66, 196), (62, 290)], 10, "#ffffff")
    line(a, [(60, 290), (180, 296), (300, 290)], THIN_W, "#9aa3bd", ends=(.2, .2))
    # the red cross on a white disc
    cr = blob([(156, 186, 1), (204, 186, 1), (204, 218, 1), (236, 218, 1), (236, 266, 1), (204, 266, 1), (204, 298, 1),
               (156, 298, 1), (156, 266, 1), (124, 266, 1), (124, 218, 1), (156, 218, 1)], .4, 5)
    a.fill(cr, RUBY[1])
    a.fill(clip(cr, half(196, 0, 96, False)), RUBY[0])
    band(a, [(162, 196), (162, 224)], 5, RUBY[2])
    a.ink(cr, MID_W, heavy=False)
    a.ink(body, MID_W, heavy=False)
    lit(a, lid, ("#f2f4fa", "#b4bccf"), half(0, 150, 0, True))
    for x in (110, 250):           # gold clasps
        c = blob([(x - 14, 160, 1), (x + 14, 160, 1), (x + 14, 192, 1), (x - 14, 192, 1)], .3, x)
        lit(a, c, GOLD, half(x + 4, 0, 90, False), MID_W * .7)
        a.fill(ell(x, 178, 3.5), GOLD[3])
    a.ink(lid, MID_W, heavy=False)
    # a sponge peeking out
    return a


# ---------- chest ----------
def chest():
    a = new()
    body = blob([(46, 176, 1), (314, 176, 1), (306, 318, 1), (54, 318, 1)], .5, 2)
    lid_pts = [(40, 180, 1)] + [(180 + 140 * math.cos(t), 182 - 104 * math.sin(t)) for t in [math.pi * (1 - i / 16) for i in range(1, 16)]] + [(320, 180, 1)]
    lid = wobble(smooth(lid_pts, True, 2), .5, 3)
    outline(a, [body, lid])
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
