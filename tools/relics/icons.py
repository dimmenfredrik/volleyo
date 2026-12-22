"""Relic icons for the game, in the Oddballs ink: one thick line round the outer silhouette,
medium lines where parts overlap, thin lines for detail, flat colour with shade and light bands.

    python tools/relics/icons.py GAME_DIR CARD_DIR [id ...]

GAME_DIR gets <id>.svg: the object alone on a clear background, filling the canvas, for the
34 px relic row and the 18 px marks under the players. CARD_DIR gets the same object on the
cream glow with sparkles, for the big pick card.
"""
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "figures"))
from oddball_lib import Art, INK, blob, ell, clip, move, smooth, star, wobble, half, shag  # noqa: E402
import relics  # noqa: E402
from relics import Knit, WOOL, OUT_W, MID_W, THIN_W  # noqa: E402

SIZE = (360, 360)
TAU = math.tau
GOLD = ("#f4b833", "#c98a12", "#ffe08a", "#9e6a0a")      # main, shade, light, deep
RUBY = ("#e2463b", "#a92b25", "#ff9b8a", "#741a16")
BONE = ("#fff3d6", "#e3cb98", "#ffffff", "#c5aa76")
STONE = ("#a39a78", "#736b51", "#cfc7a2", "#4e4936")
MOSS = ("#6db544", "#3f8226", "#a7e07e", "#2c5e1a")
PINE = ("#2f8a5a", "#1d5e3c", "#55b07c", "#123e27")
GLASS = ("#bfe6ff", "#86bfe8", "#ffffff", "#5b93c4")
TIN = ("#c3cedd", "#8593ab", "#eef3fa", "#5d6a82")
WOOD = ("#a0643a", "#6e4024", "#c98a5a", "#4d2b17")
INKBLUE = ("#4a54c8", "#2b308c", "#8f95ff", "#1b1d5a")
CORAL = ("#e2655a", "#b23d3d", "#ff9d82", "#7d2228")
PURPLE = ("#9a5fd0", "#6a3a9a", "#c7a0f0", "#47236b")
ORANGE = ("#f7931e", "#d0650b", "#ffc069", "#a34a05")
PAPER = ("#f6e2b0", "#d9bb7a", "#fff6da", "#b08f4e")
SHADE_BLACK = ("#34304a", "#1f1c2e", "#5a5578", "#100d18")


def fit(a, box=(6, 6, 354, 354), most=1.6):
    """Scale and centre everything drawn into the box, strokes included."""
    rows = a.out
    xs, ys = [], []
    for r in rows:
        nums = [float(v) for v in re.findall(r"-?\d+\.\d+", r.split('"')[1])]
        pad = float((re.findall(r'stroke-width="([\d.]+)"', r) or ["0"])[0]) / 2
        xs += [nums[i] - pad for i in range(0, len(nums), 2)] + [nums[i] + pad for i in range(0, len(nums), 2)]
        ys += [nums[i] - pad for i in range(1, len(nums), 2)] + [nums[i] + pad for i in range(1, len(nums), 2)]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    k = min((box[2] - box[0]) / (x1 - x0), (box[3] - box[1]) / (y1 - y0), most)
    cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2

    def one(r):
        head, d, tail = r.split('"', 2)[0], r.split('"')[1], r.split('"', 2)[2]
        vals = d.replace("M", " M ").replace("L", " L ").replace("Z", " Z ").split()
        out, i = [], 0
        while i < len(vals):
            v = vals[i]
            if v in "MLZ":
                out.append(v)
                i += 1
            else:
                out.append("%.1f %.1f" % (cx + (float(v) - mx) * k, cy + (float(vals[i + 1]) - my) * k))
                i += 2
        d2 = "".join(o if o in "MLZ" else o for o in out)
        tail = re.sub(r'stroke-width="([\d.]+)"', lambda m: 'stroke-width="%.1f"' % (float(m.group(1)) * k), tail)
        return head + '"' + d2 + '"' + tail
    a.out = [one(r) for r in rows]
    return a


def card(a, sparkles=((312, 58, 17), (46, 250, 12), (318, 300, 10), (58, 62, 8))):
    """The big version: glow disc behind, the object a little smaller, sparkles around."""
    c = Art("head")
    c.size = SIZE
    c.fill(ell(180, 182, 152, 152), "#ffe7a0")
    c.fill(ell(180, 182, 122, 122), "#fff4cf")
    obj = Art("head")
    obj.size = SIZE
    obj.out = list(a.out)
    fit(obj, (40, 34, 320, 326))
    c.out += obj.out
    for x, y, r in sparkles:
        s = star(x, y, r, 0, 4, .32)
        c.ink(s, OUT_W * .55, heavy=False)
        c.fill(s, GOLD[0])
        c.fill(star(x - r * .08, y - r * .08, r * .45, 0, 4, .4), "#fff3d6")
    return c


def new():
    a = Art("head")
    a.size = SIZE
    return a


def line(a, pts, w=THIN_W, color=INK, ends=(.4, .4), amp=.2, seed=3):
    a.brush(pts, w, color, ends=ends, amp=amp, seed=seed)


def band(a, pts, w, color, ends=(.15, .15)):
    """A light or shade band: a soft-ended brush stroke of colour, no ink."""
    a.brush(pts, w, color, ends=ends, amp=.2)


def lit(a, poly, pal, window, edge=MID_W):
    """Flat colour with its shade outside a lit window, and a medium edge."""
    a.fill(poly, pal[1])
    a.fill(clip(poly, window), pal[0])
    if edge:
        a.ink(poly, edge, heavy=False)


def outline(a, polys, w=OUT_W):
    for p in polys:
        a.ink(p, w, heavy=False)


def arc(x, y, rx, ry, a0, a1, n=24, rot=0):
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    out = []
    for i in range(n + 1):
        t = math.radians(a0 + (a1 - a0) * i / n)
        u, v = rx * math.cos(t), ry * math.sin(t)
        out.append((x + u * c - v * s, y + u * s + v * c))
    return out


def glint(a, x, y, r, color="#ffffff"):
    a.fill(star(x, y, r, 0, 4, .28), color)


class Ribbon:
    """A shape along a centre line: P(t, u) is the point at t in 0..1 along it, u in -1..1
    across it, scaled by the widths w(t) -> (left, right)."""

    def __init__(self, pts, w, step=1.2):
        mid = smooth(pts, False, step)
        s, self.f = 0.0, []
        for i, p in enumerate(mid):
            if i:
                s += math.dist(p, mid[i - 1])
            a_, b_ = mid[max(0, i - 1)], mid[min(len(mid) - 1, i + 1)]
            n = math.hypot(b_[0] - a_[0], b_[1] - a_[1]) or 1
            self.f.append((s, p, ((b_[0] - a_[0]) / n, (b_[1] - a_[1]) / n)))
        self.L = s
        self.w = w

    def at(self, t):
        s = min(max(t, 0), 1) * self.L
        f = self.f
        lo, hi = 0, len(f) - 1
        while hi - lo > 1:
            m = (lo + hi) // 2
            lo, hi = (m, hi) if f[m][0] <= s else (lo, m)
        (s0, p0, t0), (s1, p1, t1) = f[lo], f[hi]
        k = (s - s0) / ((s1 - s0) or 1)
        return (p0[0] + (p1[0] - p0[0]) * k, p0[1] + (p1[1] - p0[1]) * k), t0

    def P(self, t, u):
        (x, y), (tx, ty) = self.at(t)
        wl, wr = self.w(min(max(t, 0), 1))
        o = u * (wr if u > 0 else wl)
        return (x - ty * o, y + tx * o)

    def side(self, u, t0=0.0, t1=1.0, n=120):
        return [self.P(t0 + (t1 - t0) * i / n, u) for i in range(n + 1)]

    def poly(self, n=160):
        return self.side(-1, 0, 1, n) + self.side(1, 0, 1, n)[::-1]

    def region(self, t0, t1, u0, u1, n=60):
        return self.side(u0, t0, t1, n) + self.side(u1, t0, t1, n)[::-1]


# ======================================================================================
def grandma_scarf():
    return relics.scarf_final(card=False)


# ---------- Gull's Feather ----------
def gull():
    a = new()
    T0 = .17                                    # where the vane starts on the shaft

    def vane(t, side):
        if t <= T0:
            return 0
        k = (t - T0) / (1 - T0)
        grow = min(1, k / .22) ** .6
        tip = math.sqrt(max(0, 1 - (max(0, k - .5) / .5) ** 2)) ** 1.15
        return (66 if side < 0 else 50) * grow * tip * (1 + .08 * math.sin(k * 3))

    shaft = lambda t: 7 - 4.5 * t
    rib = Ribbon([(64, 324), (96, 268), (150, 190), (220, 112), (300, 58)],
                 lambda t: (max(shaft(t), vane(t, -1)), max(shaft(t), vane(t, 1))))
    splits = {-1: (.5,), 1: (.62,)}

    def edge(u):
        pts = []
        for i in range(501):
            t = i / 500
            v = u
            for ts in splits[u]:
                if ts - .07 < t <= ts:
                    v = u * (1 - .28 * (t - (ts - .07)) / .07)
            pts.append(rib.P(t, v))
        return pts
    feather = wobble(edge(-1) + edge(1)[::-1], .5, 11)
    # wisps of down at the foot of the vane
    wisps = []
    for j, (t, u, l, bend) in enumerate(((.17, -1, 40, -.6), (.17, 1, 32, .6))):
        (x, y), (tx, ty) = rib.at(t)
        nx, ny = -ty * u, tx * u
        pts = [(x, y), (x + nx * l * .5 - tx * 6, y + ny * l * .5 - ty * 6),
               (x + nx * l - tx * (10 + bend * 10), y + ny * l - ty * (10 + bend * 10))]
        w = Ribbon(pts, lambda t: (7 * (1 - t) ** .6 + .8, 7 * (1 - t) ** .6 + .8))
        wisps.append(wobble(w.poly(30), .3, j))
    shaft_line = [rib.P(t / 50, 0) for t in range(0, 48)]
    # 1. silhouette
    outline(a, wisps + [feather])
    for w in wisps:
        a.fill(w, "#e4e9f3")
        a.ink(w, MID_W * .7, heavy=False)
    # 2. the vane: white above the shaft, grey below, darker towards the lower edge
    a.fill(feather, "#f6f8fc")
    a.fill(rib.region(.1, 1, 0, 1.2, 200), "#d3daea")
    a.fill(rib.region(.2, 1, .62, 1.2, 200), "#aeb8d0")
    band(a, [rib.P(t, .4) for t in (.3, .45, .6, .72)], 6, "#e6ebf5")
    # the gold tip: a chevron dipped in gold
    A = rib.P(.8, 0)
    arms = [rib.P(.9, u) for u in (-1.3, 1.3)]
    (ex, ey), (etx, ety) = rib.at(1)
    far = [(A[0] + (b[0] - A[0]) * 4, A[1] + (b[1] - A[1]) * 4) for b in arms]
    tip = clip(feather, [A, far[0], (ex + etx * 200, ey + ety * 200), far[1]])
    a.fill(tip, GOLD[0])
    a.fill(clip(tip, half(*rib.P(.9, 0), -40, False)), GOLD[1])
    band(a, [rib.P(t, -.55) for t in (.86, .91, .95)], 6, GOLD[2])
    # a gold edge along the upper side
    a.fill(rib.region(.22, .86, -1.1, -.83, 200), GOLD[0])
    a.fill(rib.region(.3, .8, -1.1, -.93, 200), GOLD[2])
    line(a, rib.side(-.83, .22, .85, 80), THIN_W, GOLD[1], ends=(.2, .2))
    # light band on the upper vane
    band(a, [rib.P(t, -.42) for t in (.26, .4, .55, .7)], 11, "#ffffff")
    # barbs: thin curved lines from the shaft out to the edge, slanting to the tip
    for i in range(16):
        t = .22 + i * .036
        for u, col in ((-1, "#b9c2d7"), (1, "#8b95ae")):
            if any(abs(t - ts + .02) < .02 for ts in splits[u]):
                continue
            cut = .8 + .07 * .8
            if t + .06 > cut:
                col = GOLD[3]
            line(a, [rib.P(t, u * .1), rib.P(t + .035, u * .5), rib.P(t + .06, u * .8)], THIN_W * .8, col, ends=(.2, .6))
    for u in (-1, 1):
        for ts in splits[u]:
            line(a, [rib.P(ts - .07, u * .3), rib.P(ts - .03, u * .6), rib.P(ts, u * .74)], MID_W * .75, INK, ends=(.2, .7))
    a.ink(tip, MID_W * .7, heavy=False)
    # 3. the gold quill running up the middle
    a.brush(shaft_line, 12, INK, ends=(.9, .2), amp=.1)
    a.brush(shaft_line, 7, GOLD[0], ends=(.9, .15), amp=.1)
    a.brush([rib.P(t / 50, .25) for t in range(0, 40)], 2.6, GOLD[1], ends=(.6, .2), amp=.1)
    a.brush([rib.P(t / 50, -.25) for t in range(1, 30)], 2.4, GOLD[2], ends=(.5, .2), amp=.1)
    a.ink(feather, MID_W, heavy=False)
    x, y = rib.P(0, 0)
    a.fill(ell(x, y, 4.5, 3.5, -55), GOLD[3])
    return a


# ---------- Old Bone ----------
def hound():
    a = new()
    ROT = -30
    T = lambda pts: move(pts, rot=ROT, about=(0, 0), dx=180, dy=180)
    R = [(-84, -25), (0, -23), (84, -25, 1),
         (96, -46), (114, -64), (138, -62), (154, -46), (154, -24), (142, -3, 1),
         (155, 20), (152, 44), (132, 64), (108, 62), (94, 44), (84, 25, 1),
         (0, 23), (-84, 25, 1),
         (-96, 46), (-114, 64), (-138, 62), (-154, 46), (-154, 24), (-142, 3, 1),
         (-155, -20), (-152, -44), (-132, -64), (-108, -62), (-94, -44)]
    base = smooth(R, True, 1.5)
    # a bite out of the top of the shaft: four rounded tooth scallops
    B0, B1, DEP = -46, 24, 25

    def dip(x):
        if not B0 < x < B1:
            return 0
        k = (x - B0) / (B1 - B0)
        return DEP * math.sin(math.pi * k) ** .7 - 5 * abs(math.sin(k * math.pi * 4)) * math.sin(math.pi * k) ** .3
    bone = T(wobble([(x, y + dip(x)) if y < 0 else (x, y) for x, y in base], .7, 5))
    outline(a, [bone])
    a.fill(bone, BONE[1])
    # light: the top of the shaft and the top left of each knob
    a.fill(clip(bone, T([(-100, -60), (100, -60), (100, 2), (-100, 2)])), BONE[0])
    for cx, cy in ((-124, -38), (124, -38), (-124, 36), (124, 36)):
        k = T([(cx - 7, cy - 7)])[0]
        a.fill(clip(bone, ell(k[0], k[1], 24, 24)), BONE[0])
    # deeper shade down the underside
    band(a, T([(-86, 15), (-40, 13), (0, 13), (40, 13), (86, 15)]), 9, BONE[3])
    for s in (1, -1):
        band(a, T([(100 * s, 46), (120 * s, 56), (144 * s, 44)]) if s > 0 else T([(-146, 40), (-130, 56), (-106, 54)]), 8, BONE[3])
        band(a, T([(146 * s, -20 * 1), (148 * s, -40), (136 * s, -54)]) if s > 0 else T([(-140, 14), (-150, 30)]), 6, BONE[1])
    # bright highlights
    for cx, cy, rx, ry in ((-132, -44, 13, 8), (116, -46, 12, 7), (-130, 28, 9, 5)):
        p = T([(cx, cy)])[0]
        a.fill(ell(p[0], p[1], rx, ry, ROT - 20), "#ffffff")
    band(a, T([(30, -15), (60, -16), (84, -18)]), 6, "#ffffff")
    band(a, T([(-86, -16), (-60, -15)]), 5, "#ffffff")
    # inside the bite: the spongy core
    core = T(smooth([(B0 + 4, -23 + 2)] + [(x, -23 + dip(x) + 4) for x in range(B0 + 8, B1 - 3, 4)] + [(B1 - 4, -21), (B1 - 12, -21 + dip(B1 - 12) + 10),
                     ((B0 + B1) / 2, -23 + DEP + 6), (B0 + 12, -21 + dip(B0 + 12) + 10)], True, 2))
    a.fill(core, "#e2c48a")
    for x, y in ((-30, -2), (-18, 1), (-6, 0), (6, -5), (-24, -7), (-12, -5)):
        p = T([(x, y)])[0]
        a.fill(ell(p[0], p[1], 2.2, 1.7), "#b8955a")
    line(a, T([(B0 + 4, -21), (B0 + 16, -23 + dip(B0 + 16) + 9), ((B0 + B1) / 2, -23 + DEP + 7), (B1 - 14, -21 + dip(B1 - 14) + 9), (B1 - 4, -21)]), THIN_W, BONE[3])
    # tooth marks: pairs of dents with a dark centre
    for x, y, r in ((-112, -8, 4.5), (-104, 6, 4), (62, 6, 4.5), (72, -6, 4), (120, 24, 3.6), (-60, 10, 3.6), (110, -30, 3.4)):
        p = T([(x, y)])[0]
        a.fill(ell(p[0], p[1], r * 1.35, r, ROT), BONE[3])
        a.fill(ell(p[0] + .8, p[1] + .8, r * .65, r * .45, ROT), INK)
    # cracks
    line(a, T([(36, -16), (42, -6), (38, 2), (46, 12)]), THIN_W * 1.1, "#a98d5a")
    line(a, T([(-130, 12), (-120, 18), (-124, 26)]), THIN_W, "#a98d5a")
    for s in (1, -1):              # the crease between the knobs at each end
        line(a, T([(142 * s, 3 * s), (128 * s, 1 * s), (116 * s, 2 * s)]), MID_W * .8, INK, ends=(.9, .2))
    a.ink(bone, MID_W, heavy=False)
    return a


# ---------- Golden Crown ----------
def king():
    a = new()
    T = lambda pts: move(pts, rot=-11, about=(0, 0), dx=182, dy=196)
    peaks = [(-118, -92), (-62, -120), (0, -150), (62, -118), (122, -84)]
    valleys = [(-92, -28), (-32, -36), (32, -36), (92, -26)]
    # the back of the crown, seen through the valleys: dark gold, lower points
    back = [(-116, 30), (-110, -50), (-70, -92), (0, -108), (70, -92), (110, -50), (116, 30)]
    back_poly = T(smooth(back + [(0, 40)], True, 2))
    top = []
    for i, p in enumerate(peaks):
        top.append((p[0], p[1], 1))
        if i < len(valleys):
            top.append((valleys[i][0], valleys[i][1], 1))
    front = [(-128, 76, 1), (-122, 10)] + top + [(130, 8), (124, 74, 1), (60, 92), (0, 98), (-64, 92)]
    front_poly = T(wobble(smooth(front, True, 2), .6, 7))
    # the right-hand point is bent over
    balls = [T([p])[0] for p in peaks]
    bx, by = balls[4]
    balls[4] = (bx + 10, by + 6)
    outline(a, [back_poly, front_poly] + [ell(x, y, 15) for x, y in balls])
    # back: the red velvet cap inside the crown
    a.fill(back_poly, RUBY[1])
    a.fill(clip(back_poly, T(ell(-30, -40, 120, 60))), RUBY[0])
    band(a, T([(-90, -50), (-50, -74), (-10, -80)]), 8, RUBY[2])
    for x in (-60, -10, 40, 84):
        line(a, T([(x, -40), (x + 6, -10), (x + 4, 20)]), THIN_W, RUBY[3])
    a.ink(back_poly, MID_W, heavy=False)
    # front face: a cylinder lit from the left
    a.fill(front_poly, GOLD[0])
    a.fill(clip(front_poly, T([(60, -200), (300, -200), (300, 200), (70, 200)])), GOLD[1])
    a.fill(clip(front_poly, T([(-104, -200), (-80, -200), (-90, 200), (-114, 200)])), GOLD[2])
    a.fill(clip(front_poly, T([(-62, -200), (-54, -200), (-62, 200), (-70, 200)])), GOLD[2])
    # the band round the bottom
    band_poly = T(smooth([(-128, 76, 1), (-126, 34, 1), (-60, 48), (0, 52), (64, 48), (128, 32, 1), (124, 74, 1), (60, 92), (0, 98), (-64, 92)], True, 2))
    a.fill(band_poly, GOLD[1])
    a.fill(clip(band_poly, T([(-200, -200), (58, -200), (58, 200), (-200, 200)])), "#e5a52a")
    a.fill(clip(band_poly, T([(-110, -200), (-84, -200), (-92, 200), (-118, 200)])), GOLD[2])
    a.ink(band_poly, MID_W * .8, heavy=False)
    # beads along the top of the band
    for i in range(13):
        x = -112 + i * 19
        y = 42 + 12 * (1 - (x / 128) ** 2) - (4 if x > 0 else 0) * (x / 128)
        p = T([(x, y - 2)])[0]
        a.fill(ell(p[0], p[1], 4.2), GOLD[2] if x < 40 else GOLD[0])
        a.ink(ell(p[0], p[1], 4.2), THIN_W * .8, heavy=False)
    # gems in the band: one big oval in the middle, round ones beside it
    for x, y, rx, ry in ((0, 74, 20, 15), (-78, 68, 12, 11), (78, 66, 12, 11)):
        c = T([(x, y)])[0]
        g = ell(c[0], c[1], rx, ry, -11, .3, 3)
        a.ink(g, MID_W * 1.2, heavy=False)
        a.fill(g, RUBY[1])
        a.fill(clip(g, ell(c[0] - rx * .25, c[1] - ry * .25, rx * .85, ry * .8)), RUBY[0])
        a.fill(ell(c[0] - rx * .35, c[1] - ry * .3, rx * .35, ry * .3, -30), RUBY[2])
        glint(a, c[0] - rx * .45, c[1] - ry * .45, max(5, rx * .45))
    # a small gem on the middle point
    c = T([(0, -82)])[0]
    g = star(c[0], c[1], 14, -11, 4, .62)
    a.ink(g, MID_W, heavy=False)
    a.fill(g, RUBY[1])
    a.fill(clip(g, ell(c[0] - 4, c[1] - 4, 10)), RUBY[0])
    glint(a, c[0] - 4, c[1] - 5, 5)
    # engraved swirls on the face
    for x, y in ((-62, -40), (62, -40)):
        p = T([(x - 10, y + 8), (x - 12, y - 6), (x, y - 12), (x + 10, y - 4), (x + 4, y + 6)])
        line(a, p, THIN_W, GOLD[3] if x > 0 else GOLD[1])
    # the dent: a little dark crease with a light rim
    line(a, T([(36, 8), (44, 18), (40, 28)]), THIN_W * 1.3, GOLD[3])
    line(a, T([(32, 10), (38, 20), (34, 28)]), THIN_W, GOLD[2])
    a.ink(front_poly, MID_W, heavy=False)
    # balls on the points
    for i, (x, y) in enumerate(balls):
        b = ell(x, y, 15)
        a.fill(b, GOLD[1])
        a.fill(clip(b, ell(x - 4, y - 4, 12)), GOLD[0])
        a.fill(ell(x - 5, y - 6, 5, 4, -30), "#fff6cc")
        a.ink(b, MID_W, heavy=False)
    # the bent point gets a crease where it folds
    p = T([(108, -60), (116, -64), (126, -62)])
    line(a, p, MID_W * .8)
    return a


# ---------- Mossy Boulder ----------
def spruce(a, x, y, h, w, lean=0, edge=True):
    """A little spruce: trunk and three jagged tiers, apex at (x, y)."""
    polys = []
    tiers = [(0, .42, .5), (.26, .7, .78), (.52, .98, 1.0)]
    for top, bot, wide in tiers:
        ty, by = y + h * top, y + h * bot
        hw = w / 2 * wide
        cx = x + lean * (top + bot) / 2
        pts = [(x + lean * top, ty, 1)]
        n = 5
        for i in range(n + 1):                    # sawtooth hem, right to left
            fx = cx + hw - 2 * hw * i / n
            pts.append((fx, by + (4 if i % 2 else -3), 1))
        polys.append(wobble(smooth(pts, True, 2), .4, int(top * 10) + 3))
    return polys


def troll():
    a = new()
    stone = blob([(58, 282), (50, 222), (66, 164), (104, 124), (166, 104), (236, 112), (288, 150), (310, 214), (302, 280), (252, 304), (172, 310), (102, 304)], 1.2, 21)
    nose = blob([(176, 206), (204, 194), (232, 206), (240, 234), (222, 256), (190, 258), (168, 240)], 1.0, 4)
    moss = wobble(shag([(70, 176), (88, 136), (130, 108), (190, 98), (246, 108), (290, 146), (300, 172), (262, 160), (226, 168), (190, 162), (150, 172), (112, 168)], 9, 22, 5, .8), .6, 8)
    tree = spruce(a, 150, 20, 110, 92, -6)
    trunk = [(140, 122), (139, 140), (152, 140), (151, 122)]
    shroom_cap = blob([(268, 286), (282, 268), (304, 266), (318, 282), (300, 290)], .5, 3)
    shroom_stem = blob([(286, 288), (288, 306), (300, 306), (299, 288)], .4, 5)
    outline(a, [stone, nose, moss, trunk, shroom_stem, shroom_cap] + tree)
    # the stone
    a.fill(stone, STONE[1])
    a.fill(clip(stone, ell(158, 184, 150, 128)), STONE[0])
    band(a, [(74, 262), (66, 222), (76, 182)], 12, STONE[2])
    band(a, [(118, 286), (180, 294), (250, 286), (290, 262)], 10, STONE[3])
    for x, y, r in ((96, 230, 3), (130, 262, 2.4), (176, 246, 2.6), (120, 200, 2), (200, 278, 2.2), (82, 196, 2), (276, 270, 2)):
        a.fill(ell(x, y, r * 1.3, r), STONE[3])
        a.fill(ell(x - 1, y - 1, r * .6, r * .5), STONE[2])
    # lichen rings
    for x, y, r in ((108, 250, 9), (154, 282, 6)):
        a.fill(ell(x, y, r, r * .8, 0, .6, 5), "#d8cf6a")
        a.ink(ell(x, y, r, r * .8, 0, .6, 5), THIN_W * .7, "#8d8a3a", heavy=False)
    # cracks
    line(a, [(70, 244), (84, 252), (88, 268), (100, 274)], THIN_W * 1.1, STONE[3])
    line(a, [(84, 252), (96, 246)], THIN_W * .8, STONE[3])
    # the face: a sleeping troll. Heavy brows, shut eyes, a potato nose, a crooked grin with one tooth
    for x, y, s in ((146, 200, 1), (258, 196, -1)):
        a.fill(ell(x, y + 4, 24, 13), STONE[1])                         # the sunken socket
        line(a, [(x - 26 * s, y - 10), (x - 6 * s, y - 20), (x + 20 * s, y - 16)], MID_W * 1.4, INK, ends=(.3, 1))
        line(a, [(x - 15, y + 2), (x - 5, y + 9), (x + 7, y + 9), (x + 15, y + 2)], MID_W, INK, ends=(.5, .5))
        for k in (-1, 0, 1):
            line(a, [(x + k * 7, y + 9.5), (x + k * 9, y + 15)], THIN_W * .9, INK, ends=(.8, .3))
    mouth = [(150, 274), (178, 282), (214, 280), (246, 270)]
    tooth = blob([(186, 280, 1), (200, 280, 1), (198, 268), (188, 268)], .2, 3)
    a.fill(tooth, BONE[0])
    a.ink(tooth, THIN_W * 1.1, heavy=False)
    line(a, smooth(mouth, False, 3), MID_W * 1.1, INK, ends=(.3, .3))
    line(a, [(146, 268), (152, 276), (148, 284)], THIN_W, INK)
    a.fill(nose, STONE[1])
    a.fill(clip(nose, ell(198, 218, 36, 30)), STONE[0])
    a.fill(ell(192, 210, 11, 7, -20), STONE[2])
    for x, y in ((192, 246), (216, 244)):
        a.fill(ell(x, y, 4, 3), STONE[3])
    a.ink(nose, MID_W, heavy=False)
    # moss on the head
    a.fill(moss, MOSS[1])
    a.fill(clip(moss, ell(176, 118, 120, 44)), MOSS[0])
    band(a, [(102, 130), (140, 112), (190, 106)], 8, MOSS[2])
    for x, y in ((120, 150), (160, 134), (204, 130), (246, 140), (276, 156), (98, 160), (182, 150)):
        line(a, [(x - 6, y + 3), (x - 2, y - 4), (x + 2, y + 2), (x + 6, y - 5)], THIN_W * .9, MOSS[3])
    for x, y in ((140, 128), (228, 124), (262, 140), (110, 144)):
        a.fill(ell(x, y, 2.6), MOSS[2])
    a.ink(moss, MID_W, heavy=False)
    # the spruce on top
    a.fill(trunk, WOOD[1])
    a.ink(trunk, MID_W * .8, heavy=False)
    for p in tree[::-1]:
        pass
    for i, p in enumerate(tree):
        a.fill(p, PINE[1])
        a.fill(clip(p, half(150 - 3 * i, 0, 84, True)), PINE[0])
        a.ink(p, MID_W, heavy=False)
    for i, (y0, y1) in enumerate(((60, 66), (88, 96), (116, 126))):
        line(a, [(132 - i * 6, y0), (140 - i * 4, y0 + 5)], THIN_W, PINE[2])
        line(a, [(160 - i * 2, y1 - 6), (168 + i * 2, y1)], THIN_W, PINE[3])
    # the mushroom
    a.fill(shroom_stem, BONE[0])
    a.ink(shroom_stem, MID_W * .7, heavy=False)
    a.fill(shroom_cap, RUBY[1])
    a.fill(clip(shroom_cap, ell(290, 272, 22, 14)), RUBY[0])
    for x, y in ((284, 276), (298, 272), (308, 280)):
        a.fill(ell(x, y, 3), "#fff3d6")
    a.ink(shroom_cap, MID_W * .8, heavy=False)
    return a


# ---------- Ink Pot ----------
def inky():
    a = new()
    pot = blob([(92, 300, 1), (82, 240), (92, 196), (138, 170), (148, 150, 1), (212, 150, 1), (222, 170), (268, 196), (278, 240), (268, 300, 1), (180, 310)], .8, 4)
    lip = blob([(134, 152), (136, 132, 1), (224, 132, 1), (226, 152)], .5, 6)
    rim = ell(180, 132, 50, 13, 0, .4, 2)
    spill = blob([(128, 140), (150, 124), (210, 122), (234, 138), (236, 164), (244, 192), (240, 212), (232, 196), (226, 172), (214, 180), (206, 214), (196, 220), (190, 186), (168, 176), (150, 182), (140, 206), (132, 196), (130, 170)], .6, 9)
    puddle = blob([(40, 300), (60, 290), (110, 294), (140, 306), (120, 318), (70, 320), (44, 314)], .8, 8)
    tent = Ribbon([(196, 136), (204, 96), (224, 58), (258, 34), (292, 44), (304, 76), (290, 100), (268, 98), (264, 80), (278, 74)],
                  lambda t: ((18 - 14 * t) * min(1, (1 - t) * 12 + .1), (18 - 14 * t) * min(1, (1 - t) * 12 + .1)))
    tpoly = wobble(tent.poly(200), .5, 3)
    outline(a, [puddle, pot, lip, spill, tpoly])
    a.fill(puddle, INKBLUE[3])
    a.fill(clip(puddle, ell(90, 300, 40, 10)), INKBLUE[1])
    band(a, [(60, 300), (90, 298)], 4, INKBLUE[2])
    a.ink(puddle, MID_W * .8, heavy=False)
    # the glass pot full of ink
    a.fill(pot, INKBLUE[1])
    a.fill(clip(pot, ell(150, 220, 108, 100)), INKBLUE[0])
    band(a, [(104, 280), (98, 238), (110, 204)], 12, INKBLUE[2])
    band(a, [(120, 286), (116, 252)], 5, "#a9adf0")
    band(a, [(262, 222), (264, 260), (256, 290)], 8, INKBLUE[3])
    # the paper label
    label = blob([(116, 226, 1), (244, 226, 1), (246, 278, 1), (114, 278, 1)], .4, 11)
    label = [(x, y + 6 * math.sin(math.pi * (x - 114) / 132)) for x, y in label]
    a.fill(label, PAPER[0])
    a.fill(clip(label, [(208, 200), (300, 200), (300, 300), (208, 300)]), PAPER[1])
    a.fill(clip(label, [(118, 200), (134, 200), (134, 300), (118, 300)]), PAPER[2])
    lab_in = [(x, y + 6 * math.sin(math.pi * (x - 114) / 132)) for x, y in [(124, 236), (236, 236), (236, 268), (124, 268)]]
    a.ink(lab_in + [lab_in[0]], THIN_W * .8, PAPER[3], closed=False, heavy=False)
    # a quill drawn on the label
    line(a, [(150, 266), (172, 254), (200, 242), (214, 240)], THIN_W * 1.1, INKBLUE[1])
    line(a, [(176, 250), (184, 244), (196, 240), (212, 238)], 5, INKBLUE[0], ends=(.2, .9))
    a.ink(label, MID_W * .8, heavy=False)
    a.ink(pot, MID_W, heavy=False)
    # the neck and lip
    a.fill(lip, INKBLUE[1])
    a.fill(clip(lip, [(120, 100), (200, 100), (200, 170), (120, 170)]), INKBLUE[0])
    a.ink(lip, MID_W, heavy=False)
    # the ink spilling over the lip and running down
    a.fill(spill, "#1e1c3e")
    a.fill(clip(spill, ell(170, 138, 50, 22)), "#2a2860")
    band(a, [(146, 136), (166, 130), (190, 129)], 5, "#7a7fe0")
    for x, y0, y1 in ((236, 168, 198), (198, 186, 208), (136, 176, 196)):
        band(a, [(x - 3, y0), (x - 2, y1)], 3, "#5b60c4")
    a.ink(spill, MID_W, heavy=False)
    # the tentacle climbing out, suckers on its inside
    a.fill(tpoly, CORAL[1])
    a.fill(clip(tpoly, half(240, 70, 30, True)), CORAL[0])
    a.fill(tent.region(.0, .55, -.9, -.45), CORAL[2])
    for i in range(9):
        t = .1 + i * .085
        x, y = tent.P(t, .5)
        r = 6.5 * (1 - t * .75)
        (tx, ty) = tent.at(t)[1]
        ang = math.degrees(math.atan2(ty, tx))
        a.fill(ell(x, y, r, r * .8, ang), "#ffd2bf")
        a.ink(ell(x, y, r, r * .8, ang), THIN_W * .8, CORAL[3], heavy=False)
        a.fill(ell(x + .5, y + .5, r * .35, r * .3, ang), CORAL[1])
    a.ink(tpoly, MID_W, heavy=False)
    # drops flying off
    for x, y, r in ((112, 112, 7), (96, 140, 5)):
        d = move(smooth([(x, y - r * 1.6, 1), (x + r * .8, y), (x, y + r * .9), (x - r * .8, y)]), rot=-30, about=(x, y))
        a.ink(d, MID_W * 1.6, heavy=False)
        a.fill(d, "#2a2860")
        a.fill(ell(x - r * .3, y - r * .1, r * .3), "#7a7fe0")
    return a


# ---------- Lucky Bucket ----------
def clover_leaf(x, y, ang, r):
    """A heart leaf pointing out from (x, y) at angle ang."""
    pts = []
    for i in range(48):
        t = 6.28318 * i / 48
        hx, hy = 16 * math.sin(t) ** 3, -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((hx * r / 16, (hy - 17) * r / 16))
    # the heart's point at (0, 0), its lobes out at angle ang
    return move(pts, rot=math.degrees(ang) + 90, about=(0, 0), dx=x, dy=y)


def bucket():
    a = new()
    R = lambda pts: move(pts, rot=-8, about=(180, 220))
    top_c, bot_c = (180, 148), (180, 306)
    rx0, ry0, rx1, ry1 = 104, 28, 80, 20
    body = R(wobble(arc(*bot_c, rx1, ry1, 0, 180, 30)[::-1][::-1] + arc(*top_c, rx0, ry0, 180, 360, 30), .7, 3))
    body = R(wobble([(top_c[0] + rx0, top_c[1])] + arc(*bot_c, rx1, ry1, 0, 180, 30) + [(top_c[0] - rx0, top_c[1])] + arc(*top_c, rx0, ry0, 180, 360, 30)[::-1][::-1], .7, 3))
    rim = R(ell(*top_c, rx0, ry0, 0, .5, 4))
    inside = R(ell(top_c[0], top_c[1] + 2, rx0 - 9, ry0 - 6, 0, .4, 6))
    handle_pts = R([(top_c[0] - rx0 + 4, top_c[1] + 6), (60, 90), (110, 36), (180, 22), (250, 36), (300, 90), (top_c[0] + rx0 - 4, top_c[1] + 6)])
    stem = Ribbon([(176, 160), (170, 120), (178, 84), (196, 62)], lambda t: (4.5, 4.5))
    cx, cy = 196, 62
    leaves = [clover_leaf(cx, cy, math.radians(d), 30) for d in (-135, -45, 45, 135)]
    leaves = [wobble(l, .4, i) for i, l in enumerate(leaves)]
    spoly = stem.poly(60)
    outline(a, [body, rim, spoly] + leaves)
    a.ink(smooth(handle_pts, False, 2), OUT_W + 6, closed=False, heavy=False)
    # handle behind: grey wire
    a.brush(smooth(handle_pts, False, 2), 7, TIN[1], ends=(1, 1), amp=.1)
    a.brush(smooth(handle_pts, False, 2)[10:-30], 2.5, TIN[2], ends=(.3, .3), amp=.1)
    # body: a tin cylinder, light at the left
    a.fill(body, TIN[0])
    a.fill(clip(body, R([(232, 0), (400, 0), (400, 400), (226, 400)])), TIN[1])
    a.fill(clip(body, R([(266, 0), (400, 0), (400, 400), (252, 400)])), TIN[3])
    a.fill(clip(body, R([(104, 0), (124, 0), (130, 400), (112, 400)])), TIN[2])
    a.fill(clip(body, R([(136, 0), (142, 0), (146, 400), (140, 400)])), TIN[2])
    # ridges round the body
    for y, rx, ry in ((204, 97, 26), (262, 88, 23)):
        rid = R(arc(180, y, rx, ry, 8, 172, 30))
        line(a, rid, MID_W * .8, INK, ends=(.5, .5))
        line(a, R(arc(180, y + 5, rx, ry, 14, 160, 30)), THIN_W, TIN[2], ends=(.3, .3))
    # the dent
    d = R([(238, 232)])[0]
    a.fill(ell(d[0], d[1], 20, 15, -20), TIN[1])
    a.fill(ell(d[0] + 4, d[1] + 3, 13, 9, -20), TIN[3])
    line(a, R(arc(238, 232, 20, 15, 140, 300, 14, -20)), THIN_W * 1.1, INK)
    line(a, R(arc(240, 234, 21, 16, -40, 100, 14, -20)), THIN_W * 1.2, TIN[2])
    # rivets for the handle ears
    for x in (top_c[0] - rx0 + 10, top_c[0] + rx0 - 10):
        p = R([(x, top_c[1] + 14)])[0]
        a.fill(ell(p[0], p[1], 8), TIN[1])
        a.fill(ell(p[0] - 1.5, p[1] - 1.5, 4), TIN[2])
        a.ink(ell(p[0], p[1], 8), THIN_W, heavy=False)
    a.ink(body, MID_W, heavy=False)
    # the inside of the rim and water in it
    a.fill(rim, TIN[2])
    a.fill(inside, TIN[3])
    water = clip(inside, R(half(180, 156, 0, False)))
    a.fill(R(ell(top_c[0], top_c[1] + 6, rx0 - 14, ry0 - 11, 0, .3, 7)), "#5bb7e6")
    band(a, R([(130, 154), (160, 158)]), 4, "#c8f0ff")
    a.ink(inside, MID_W * .8, heavy=False)
    a.ink(rim, MID_W, heavy=False)
    # the four-leaf clover
    a.fill(spoly, MOSS[1])
    band(a, [stem.P(t, -.3) for t in (.1, .5, .9)], 2.4, MOSS[2])
    a.ink(spoly, MID_W * .7, heavy=False)
    for i, l in enumerate(leaves):
        a.fill(l, "#3f9a2e")
        a.fill(clip(l, ell(cx - 8, cy - 8, 42)), "#5cc04a")
        a.ink(l, MID_W, heavy=False)
    for d in (-135, -45, 45, 135):
        r = math.radians(d)
        tip = (cx + math.cos(r) * 26, cy + math.sin(r) * 26)
        line(a, [(cx + math.cos(r) * 4, cy + math.sin(r) * 4), tip], THIN_W, "#2c6e1f")
        # a pale chevron on each leaf
        m = (cx + math.cos(r) * 17, cy + math.sin(r) * 17)
        for s in (-1, 1):
            q = (m[0] + math.cos(r + s * 1.2) * 8, m[1] + math.sin(r + s * 1.2) * 8)
            line(a, [m, q], THIN_W * .9, "#b7ec8a")
    band(a, [(cx - 30, cy - 10), (cx - 24, cy - 22)], 5, "#b7ec8a")
    a.fill(ell(cx, cy, 4.5), "#2c6e1f")
    return a


# ---------- Pirate Map ----------
def skull():
    a = new()
    R = lambda pts: move(pts, rot=-10, about=(180, 180))
    sheet = R(wobble(smooth([(84, 96, 1), (180, 88), (276, 96, 1), (278, 180), (276, 264, 1), (230, 270), (196, 262), (150, 272), (84, 264, 1), (82, 180)], True, 2), .8, 4))
    rolls = []
    for x in (84, 276):
        rolls.append(R(blob([(x - 18, 84, 1), (x + 18, 84, 1), (x + 20, 180), (x + 18, 276, 1), (x - 18, 276, 1), (x - 20, 180)], .5, 2)))
    ends = [R(ell(x, 84, 18, 8, 0, .3, 3)) for x in (84, 276)]
    outline(a, [sheet] + rolls + ends)
    a.fill(sheet, PAPER[0])
    a.fill(clip(sheet, R(half(180, 236, 4, False))), PAPER[1])
    band(a, R([(112, 108), (180, 104), (250, 108)]), 7, PAPER[2])
    # stains and fold creases
    a.fill(R(ell(236, 128, 22, 14, 10, 1, 3)), "#e8cf94")
    line(a, R([(180, 100), (178, 180), (182, 262)]), THIN_W, PAPER[3])
    line(a, R([(104, 180), (180, 178), (258, 182)]), THIN_W * .8, PAPER[3])
    # sea waves
    for x, y in ((118, 128), (130, 240), (238, 230), (250, 160)):
        line(a, R([(x - 9, y), (x - 4, y - 4), (x, y), (x + 4, y - 4), (x + 9, y)]), THIN_W, "#5a8fb8")
    # the island
    isl = R(blob([(130, 196), (138, 160), (170, 146), (212, 152), (236, 178), (230, 214), (196, 226), (156, 222)], 2.2, 7))
    a.fill(isl, "#c9cf7a")
    a.fill(clip(isl, R(half(180, 196, 0, False))), "#a7ae58")
    a.ink(isl, MID_W * .7, "#7a5a2e", heavy=False)
    # palm on the island
    p = R([(158, 190), (154, 172), (160, 160)])
    line(a, p, THIN_W * 1.4, "#7a5a2e", ends=(.8, .5))
    for ang in (-150, -100, -40, 10):
        r = math.radians(ang)
        q = R([(160, 160)])[0]
        line(a, [q, (q[0] + math.cos(r) * 12, q[1] + math.sin(r) * 10 + 2), (q[0] + math.cos(r) * 18, q[1] + math.sin(r) * 14 + 6)], THIN_W * 1.3, "#4f8a2c", ends=(.6, .3))
    # the dashed path to the X
    path = smooth(R([(112, 250), (140, 232), (150, 206), (176, 196), (200, 186)]), False, 1)
    acc = 0
    for i in range(1, len(path)):
        acc += math.dist(path[i], path[i - 1])
        if int(acc / 9) % 2 == 0:
            a.fill(ell(path[i][0], path[i][1], 2.6), RUBY[1])
    # the big X
    xc = R([(204, 184)])[0]
    for s in (1, -1):
        pts = [(xc[0] - 26, xc[1] - 26 * s), (xc[0], xc[1]), (xc[0] + 26, xc[1] + 26 * s)]
        a.brush(pts, 22, INK, ends=(.8, .8), amp=.3, seed=4 + s)
    for s in (1, -1):
        pts = [(xc[0] - 24, xc[1] - 24 * s), (xc[0], xc[1]), (xc[0] + 24, xc[1] + 24 * s)]
        a.brush(pts, 13, RUBY[0], ends=(.7, .7), amp=.3, seed=4 + s)
    band(a, [(xc[0] - 18, xc[1] - 20), (xc[0] - 8, xc[1] - 9)], 4, RUBY[2])
    # compass rose in the corner
    c = R([(236, 236)])[0]
    rose = star(c[0], c[1], 17, -10, 4, .3)
    a.fill(rose, PAPER[0])
    a.fill(clip(rose, half(c[0], c[1], 80, True)), PAPER[3])
    a.ink(rose, THIN_W, "#7a5a2e", heavy=False)
    a.ink(ell(c[0], c[1], 9), THIN_W * .8, "#7a5a2e", heavy=False)
    a.ink(sheet, MID_W, heavy=False)
    # the two rolls: paper cylinders, light on the left of each
    for i, (r, e, x) in enumerate(zip(rolls, ends, (84, 276))):
        a.fill(r, PAPER[1])
        a.fill(clip(r, R([(x - 30, 0), (x + 2, 0), (x + 2, 400), (x - 30, 400)])), PAPER[0])
        a.fill(clip(r, R([(x - 13, 0), (x - 7, 0), (x - 7, 400), (x - 13, 400)])), PAPER[2])
        a.fill(clip(r, R([(x + 10, 0), (x + 30, 0), (x + 30, 400), (x + 10, 400)])), PAPER[3])
        a.ink(r, MID_W, heavy=False)
        a.fill(e, PAPER[1])
        cx_, cy_ = R([(x, 84)])[0]
        sp = [(cx_ + math.cos(t * .4) * (13 - t * .5) , cy_ + math.sin(t * .4) * (5.5 - t * .2)) for t in range(0, 24)]
        line(a, sp, THIN_W, PAPER[3], ends=(.6, .2))
        a.ink(e, MID_W * .8, heavy=False)
    # a red ribbon tied round the left roll
    rb = R([(66, 196), (104, 196), (104, 212), (66, 212)])
    a.fill(rb, RUBY[0])
    a.fill(clip(rb, R([(86, 150), (120, 150), (120, 260), (86, 260)])), RUBY[1])
    a.ink(rb, MID_W * .7, heavy=False)
    return a


# ---------- Lamp Glow ----------
def moth():
    a = new()
    R = lambda pts: move(pts, rot=10, about=(180, 200))
    glass = R(wobble(smooth([(180, 34, 1), (196, 40), (252, 70), (276, 132), (258, 196), (222, 236), (214, 262, 1), (146, 262, 1), (138, 236), (102, 196), (84, 132), (108, 70), (164, 40)], True, 2), .6, 3))
    nub = R(blob([(170, 40), (174, 22), (186, 22), (190, 40)], .3, 2))
    base = R(blob([(146, 258, 1), (214, 258, 1), (212, 304, 1), (148, 304, 1)], .4, 5))
    tip = R(blob([(160, 300), (200, 300), (194, 326), (180, 334), (166, 326)], .4, 6))
    rays = []
    for ang in (-150, -115, -65, -30, 10, 170):
        r = math.radians(ang)
        c = R([(180, 136)])[0]
        d0, d1 = 128, 166
        rays.append(Ribbon([(c[0] + math.cos(r) * d0, c[1] + math.sin(r) * d0), (c[0] + math.cos(r) * d1, c[1] + math.sin(r) * d1)],
                           lambda t: (7 - 2 * t, 7 - 2 * t)))
    rpolys = [wobble(r_.poly(30) + [], .3, i) for i, r_ in enumerate(rays)]
    rpolys = [p for p in rpolys]
    outline(a, [glass, nub, base, tip])
    for r_ in rays:
        pts = [r_.P(t / 10, 0) for t in range(11)]
        a.brush(pts, 22, INK, ends=(1, .7), amp=.1)
    for r_ in rays:
        pts = [r_.P(t / 10, 0) for t in range(11)]
        a.brush(pts, 10, "#ffd84a", ends=(1, .6), amp=.1)
        a.brush(pts[:6], 4, "#fff6c8", ends=(.6, .6), amp=.1)
    # the glowing glass: amber at the rim, hot white at the heart
    c = R([(180, 140)])[0]
    a.fill(glass, "#f6b42e")
    a.fill(clip(glass, ell(c[0] - 6, c[1] - 4, 92, 104)), "#ffd84a")
    a.fill(clip(glass, ell(c[0], c[1] + 4, 66, 74)), "#ffe98a")
    a.fill(ell(c[0], c[1] + 10, 40, 40), "#fff6c8")
    a.fill(ell(c[0], c[1] + 10, 22, 22), "#ffffff")
    # wires and the zigzag filament
    l0, r0, l1, r1 = R([(166, 250), (194, 250), (156, 150), (204, 150)])
    for p, q in ((l0, l1), (r0, r1)):
        line(a, [p, ((p[0] + q[0]) / 2 - 2, (p[1] + q[1]) / 2), q], THIN_W, "#8a5a16", ends=(.8, .8))
    zig = R([(156, 150), (164, 138), (172, 152), (180, 138), (188, 152), (196, 138), (204, 150)])
    a.brush(smooth(zig, False, 1), 9, "#ff8a1e", ends=(.8, .8), amp=.1)
    a.brush(smooth(zig, False, 1), 3.2, "#ffffff", ends=(.8, .8), amp=.1)
    stem = R(blob([(170, 252), (172, 206), (188, 206), (190, 252)], .3, 4))
    a.fill(stem, "#f2d27a")
    a.ink(stem, THIN_W, "#b8862a", heavy=False)
    # the glass catches the light: one long band, one spot
    band(a, R([(112, 160), (106, 120), (122, 82), (150, 58)]), 14, "#ffffff")
    a.fill(R(ell(236, 96, 7, 10, 30)), "#ffffff")
    band(a, R([(252, 150), (240, 196), (220, 226)]), 7, "#e09a1e")
    a.ink(glass, MID_W, heavy=False)
    a.fill(nub, "#ffe98a")
    a.fill(clip(nub, R([(180, 0), (220, 0), (220, 60), (180, 60)])), "#f6b42e")
    a.ink(nub, MID_W * .8, heavy=False)
    # the brass screw base: ridged bands with light and shade
    a.fill(base, GOLD[1])
    a.fill(clip(base, R([(140, 200), (184, 200), (184, 340), (140, 340)])), GOLD[0])
    a.fill(clip(base, R([(152, 200), (162, 200), (162, 340), (152, 340)])), GOLD[2])
    a.fill(clip(base, R([(200, 200), (230, 200), (230, 340), (200, 340)])), GOLD[3])
    for y in (270, 284, 298):
        line(a, R([(146, y - 4), (180, y + 3), (214, y - 4)]), MID_W * .8, INK, ends=(.6, .6))
        line(a, R([(152, y - 8), (176, y - 3)]), THIN_W, "#fff3c0", ends=(.3, .3))
    a.ink(base, MID_W, heavy=False)
    a.fill(tip, "#5b5468")
    a.fill(clip(tip, R([(140, 280), (182, 280), (182, 340), (140, 340)])), "#8a8299")
    a.fill(R(ell(176, 324, 6, 4)), GOLD[0])
    a.ink(tip, MID_W, heavy=False)
    # a little moth resting on the glass
    m = R([(236, 196)])[0]
    for s in (-1, 1):
        w = ell(m[0] + s * 18, m[1] - 2, 21, 15, s * 25, .4, 3 + s)
        a.ink(w, MID_W * 1.4, heavy=False)
        a.fill(w, "#d9c7a8")
        a.fill(clip(w, ell(m[0] + s * 22, m[1] + 4, 16, 12)), "#b39a76")
        a.fill(ell(m[0] + s * 19, m[1] - 3, 5.5, 4.6), "#7a5f44")
        a.fill(ell(m[0] + s * 19, m[1] - 3, 2.2, 1.8), "#f2e4c8")
    body = ell(m[0], m[1] + 2, 6.5, 15, 0, .3, 4)
    a.fill(body, "#5b4636")
    a.ink(body, THIN_W, heavy=False)
    for s in (-1, 1):
        line(a, [(m[0] + s * 2, m[1] - 11), (m[0] + s * 9, m[1] - 22), (m[0] + s * 15, m[1] - 25)], THIN_W * 1.1, INK)
    return a


# ---------- Hot Sauce ----------
def flame(x, y, k):
    """A flame shape standing on (x, y): a big tongue and two side licks."""
    return blob([(x, y), (x - 13 * k, y - 8 * k), (x - 15 * k, y - 24 * k), (x - 9 * k, y - 34 * k, 1), (x - 6 * k, y - 22 * k),
                 (x + 1 * k, y - 46 * k, 1), (x + 10 * k, y - 30 * k), (x + 12 * k, y - 38 * k, 1), (x + 16 * k, y - 20 * k),
                 (x + 13 * k, y - 7 * k)], .3, 4)


def chilli():
    a = new()
    R = lambda pts: move(pts, rot=-9, about=(180, 200))
    bottle = R(wobble(smooth([(160, 76, 1), (200, 76, 1), (202, 122), (240, 166), (250, 210), (248, 312, 1), (112, 312, 1), (110, 210), (120, 166), (158, 122)], True, 2), .6, 5))
    neck_ring = R(blob([(150, 80, 1), (210, 80, 1), (210, 96, 1), (150, 96, 1)], .3, 2))
    cap = R(blob([(152, 82, 1), (154, 36), (166, 26), (194, 26), (206, 36), (208, 82, 1)], .4, 3))
    pepper = Ribbon(R([(260, 250), (272, 284), (262, 316), (236, 336)]), lambda t: (13 * (1 - t) ** .7 + 1, 13 * (1 - t) ** .7 + 1))
    ppoly = wobble(pepper.poly(80), .3, 3)
    pstem = R(blob([(252, 236), (262, 220), (270, 222), (266, 240)], .3, 4))
    outline(a, [bottle, cap, neck_ring, ppoly, pstem])
    # the sauce in the glass: deep red, light down the left, dark down the right
    a.fill(bottle, "#9a1418")
    a.fill(clip(bottle, R([(60, 0), (214, 0), (220, 400), (60, 400)])), "#d8282c")
    a.fill(clip(bottle, R([(126, 0), (146, 0), (146, 400), (126, 400)])), "#ff6a5a")
    band(a, R([(136, 296), (134, 240), (140, 196), (156, 160), (172, 118)]), 5, "#ffd0c4")
    a.fill(clip(bottle, R([(232, 0), (300, 0), (300, 400), (232, 400)])), "#6e0c12")
    # bubbles in the sauce
    for x, y, r in ((222, 150, 4), (214, 170, 2.6), (186, 120, 3)):
        q = R([(x, y)])[0]
        a.ink(ell(q[0], q[1], r), THIN_W * .7, "#ff9a8a", heavy=False)
    # the label: cream band round the bottle, with a flame
    lab = R(smooth([(112, 196, 1), (180, 206), (250, 196, 1), (250, 290, 1), (180, 300), (112, 290, 1)], True, 2))
    a.fill(lab, "#fff3d6")
    a.fill(clip(lab, R([(214, 0), (300, 0), (300, 400), (214, 400)])), "#e6cf9f")
    a.fill(clip(lab, R([(126, 0), (136, 0), (136, 400), (126, 400)])), "#ffffff")
    for y0 in (210, 282):
        line(a, R([(118, y0 - 6), (180, y0 + 4), (244, y0 - 6)]), THIN_W, "#c9a46a", ends=(.3, .3))
    f = flame(*R([(180, 278)])[0], 1.45)
    f = move(f, rot=-9, about=R([(180, 278)])[0])
    a.ink(f, MID_W, heavy=False)
    a.fill(f, "#ff8a1e")
    fi = move(f, about=R([(180, 274)])[0], k=.62)
    a.fill(fi, "#ffd84a")
    fc = move(f, about=R([(180, 272)])[0], k=.3)
    a.fill(fc, "#fff6c8")
    a.ink(lab, MID_W, heavy=False)
    a.ink(bottle, MID_W, heavy=False)
    # neck ring and the green cap with ridges
    a.fill(neck_ring, "#c9a46a")
    a.ink(neck_ring, MID_W * .8, heavy=False)
    a.fill(cap, "#33802f")
    a.fill(clip(cap, R([(140, 0), (190, 0), (190, 100), (140, 100)])), "#5cb83a")
    a.fill(clip(cap, R([(160, 0), (168, 0), (168, 100), (160, 100)])), "#9be070")
    for x in (162, 174, 186, 198):
        line(a, R([(x, 40), (x, 78)]), THIN_W, "#235c20", ends=(.3, .3))
    a.ink(cap, MID_W, heavy=False)
    # a drip of sauce down from under the cap
    drip = R(blob([(196, 94), (206, 96), (208, 130), (204, 142), (198, 138), (198, 118)], .3, 5))
    a.fill(drip, "#d8282c")
    a.fill(R(ell(202, 134, 2, 4)), "#ff8a7a")
    a.ink(drip, MID_W * .7, heavy=False)
    # a small chilli pepper leaning on the bottle
    a.fill(ppoly, "#b51a23")
    a.fill(pepper.region(0, .9, -1, .1), "#e2343a")
    a.fill(pepper.region(.08, .6, -.7, -.35), "#ff8a7a")
    a.ink(ppoly, MID_W, heavy=False)
    a.fill(pstem, "#5cb83a")
    a.ink(pstem, MID_W * .8, heavy=False)
    return a


# ---------- Snow Globe ----------
def yeti():
    a = new()
    cx, cy, r = 180, 150, 124
    globe = ell(cx, cy, r, r, 0, .6, 4)
    base = blob([(80, 262, 1), (280, 262, 1), (300, 326, 1), (60, 326, 1)], .6, 3)
    top = ell(cx, 262, 100, 16, 0, .4, 6)
    outline(a, [globe, base, top])
    # inside: winter sky, a snowy mound, a tiny goal
    a.fill(globe, "#8fc4ea")
    a.fill(clip(globe, ell(cx - 18, cy - 24, 112, 108)), "#b8def7")
    a.fill(clip(globe, ell(cx - 30, cy - 40, 80, 72)), "#d6edfc")
    mound = clip(globe, blob([(40, 230), (90, 200), (180, 190), (270, 204), (330, 230), (330, 300), (40, 300)], .6, 4))
    a.fill(mound, "#ffffff")
    a.fill(clip(mound, half(180, 230, -6, False)), "#cfe0f2")
    band(a, [(96, 206), (150, 196), (200, 196)], 5, "#ffffff")
    # the goal: posts, bar and a net behind
    gx0, gx1, gy0, gy1 = 118, 242, 122, 206
    net = [(gx0 + 10, gy0 + 12), (gx1 - 10, gy0 + 12), (gx1 - 10, gy1 - 8), (gx0 + 10, gy1 - 8)]
    for i in range(1, 9):
        x = gx0 + 10 + (gx1 - gx0 - 20) * i / 9
        line(a, [(x, gy0 + 12), (x + 0, gy1 - 8)], THIN_W * .7, "#6a8fb8", ends=(.6, .6))
    for j in range(1, 5):
        y = gy0 + 12 + (gy1 - gy0 - 20) * j / 5
        line(a, [(gx0 + 10, y), (gx1 - 10, y)], THIN_W * .7, "#6a8fb8", ends=(.6, .6))
    for p, q in ((net[0], (gx0, gy0)), (net[1], (gx1, gy0)), (net[2], (gx1, gy1)), (net[3], (gx0, gy1))):
        line(a, [p, q], THIN_W * .7, "#6a8fb8")
    frame = [(gx0, gy1), (gx0, gy0), (gx1, gy0), (gx1, gy1)]
    a.ink(frame, 13, INK, closed=False, heavy=False)
    a.ink(frame, 6.5, "#ffffff", closed=False, heavy=False)
    line(a, [(gx0 - 2, gy0 + 4), (gx1 - 10, gy0 + 4)], 2, "#cfe0f2")
    for x in (gx0, gx1):
        a.fill(ell(x, gy1 + 1, 14, 4), "#cfe0f2")
    # the ball in front of it
    b = ell(206, 218, 11, 11)
    a.fill(b, "#ffffff")
    a.fill(clip(b, half(206, 218, 30, False)), "#cfe0f2")
    a.fill(star(206, 218, 4.5, 0, 5, .9), INK)
    a.ink(b, THIN_W * 1.1, heavy=False)
    # snowflakes drifting
    for x, y, s in ((92, 110, 6), (130, 70, 4), (264, 100, 5), (220, 60, 3.5), (282, 160, 4), (80, 170, 3.5), (178, 92, 3), (248, 178, 3)):
        a.fill(ell(x, y, s), "#ffffff")
    for x, y in ((106, 140), (266, 136), (160, 50)):
        for k in range(3):
            t = math.radians(k * 60)
            line(a, [(x - math.cos(t) * 7, y - math.sin(t) * 7), (x + math.cos(t) * 7, y + math.sin(t) * 7)], 2.2, "#ffffff", ends=(.6, .6))
    # glass: a long light band, a spot, and the darker curve on the far side
    band(a, arc(cx, cy, r - 18, r - 18, 160, 250, 20), 14, "#ffffff")
    a.fill(ell(cx + 64, cy - 72, 10, 7, 40), "#ffffff")
    band(a, arc(cx, cy, r - 10, r - 10, -40, 50, 20), 7, "#5f95c4")
    a.ink(globe, MID_W, heavy=False)
    # the wooden base with a gold plaque
    a.fill(base, WOOD[1])
    a.fill(clip(base, [(40, 240), (210, 240), (220, 340), (40, 340)]), WOOD[0])
    a.fill(clip(base, [(90, 240), (104, 240), (90, 340), (76, 340)]), WOOD[2])
    for y in (284, 306):
        line(a, [(76 + (y - 270) * .3, y), (130, y + 2), (170, y - 1)], THIN_W, WOOD[3], ends=(.2, .6))
    line(a, [(220, 300), (262, 302), (284, 298)], THIN_W, WOOD[3], ends=(.4, .2))
    a.ink(base, MID_W, heavy=False)
    a.fill(top, WOOD[1])
    a.fill(clip(top, half(180, 262, 0, True)), WOOD[3])
    a.ink(top, MID_W * .8, heavy=False)
    plaque = blob([(142, 282, 1), (218, 282, 1), (216, 310, 1), (144, 310, 1)], .3, 3)
    a.fill(plaque, GOLD[0])
    a.fill(clip(plaque, [(190, 270), (230, 270), (230, 320), (190, 320)]), GOLD[1])
    line(a, [(152, 288), (176, 288)], 2.4, GOLD[2])
    for k in range(3):                 # a snowflake engraved on the plaque
        t = math.radians(k * 60 + 90)
        line(a, [(180 - math.cos(t) * 8, 296 - math.sin(t) * 8), (180 + math.cos(t) * 8, 296 + math.sin(t) * 8)], 2.2, GOLD[3], ends=(.6, .6))
    a.ink(plaque, MID_W * .7, heavy=False)
    return a


# ---------- Magic Wand ----------
def facets(a, x, y, r, rot, n=5, inner=.45, light=(-.6, -.8), pal=GOLD):
    """A star cut into facets: each arm half lit, half in shade, by where it faces."""
    pts = star(x, y, r, rot, n, inner)
    for i in range(len(pts)):
        p, q = pts[i], pts[(i + 1) % len(pts)]
        mx, my = (p[0] + q[0]) / 2 - x, (p[1] + q[1]) / 2 - y
        m = math.hypot(mx, my) or 1
        d = (mx * light[0] + my * light[1]) / m
        col = pal[2] if d > .45 else pal[0] if d > -.25 else pal[1]
        a.fill([(x, y), p, q], col)
    return pts


def chameleon():
    a = new()
    wand = Ribbon([(64, 316), (200, 160)], lambda t: (15, 15))
    stick = wobble(wand.poly(60) , .3, 3)
    sx, sy, sr = 236, 118, 86
    star_pts = star(sx, sy, sr, 12, 5, .5)
    star_poly = wobble(smooth([(p[0], p[1], 1) for p in star_pts], True, 2), .3, 5)
    sparks = [(92, 176, 20), (122, 104, 14), (322, 238, 18), (290, 290, 11), (60, 236, 9)]
    sp_polys = [star(x, y, r, 0, 4, .3) for x, y, r in sparks]
    outline(a, [stick, star_poly] + sp_polys)
    # the stick: dark, with a white tip and gold bands
    a.fill(stick, "#3a3150")
    a.fill(wand.region(0, 1, -1, -.05), "#5c4f86")
    band(a, [wand.P(t, -.55) for t in (.18, .5, .9)], 5, "#a597d6")
    a.fill(wand.region(-.02, .16, -1.02, 1.02), "#ffffff")
    a.fill(wand.region(-.02, .16, .1, 1.02), "#d6dae8")
    for t0 in (.72, .84):
        a.fill(wand.region(t0, t0 + .05, -1.02, 1.02), GOLD[0])
        a.fill(wand.region(t0, t0 + .05, .1, 1.02), GOLD[1])
        line(a, [wand.P(t0, -1), wand.P(t0, 1)], THIN_W)
        line(a, [wand.P(t0 + .05, -1), wand.P(t0 + .05, 1)], THIN_W)
    line(a, [wand.P(.16, -1), wand.P(.16, 1)], MID_W * .7)
    a.ink(stick, MID_W, heavy=False)
    # the star, cut into facets, with a cheeky shine
    facets(a, sx, sy, sr, 12, 5, .5)
    a.fill(star(sx, sy, sr * .36, 12, 5, .5), "#ffe98a")
    a.ink(star_poly, MID_W, heavy=False)
    for i in range(5):
        p = star_pts[i * 2]
        line(a, [(sx + (p[0] - sx) * .2, sy + (p[1] - sy) * .2), (sx + (p[0] - sx) * .78, sy + (p[1] - sy) * .78)], THIN_W, GOLD[3], ends=(.2, .8))
    glint(a, sx - 30, sy - 26, 14)
    # sparks: little four-point stars in gold and chameleon green
    for (x, y, r), p in zip(sparks, sp_polys):
        col = ("#7bd84a", "#4fa52e") if r in (14, 11) else (GOLD[0], GOLD[1])
        a.fill(p, col[0])
        a.fill(clip(p, half(x, y, 45, False)), col[1])
        a.fill(star(x - r * .1, y - r * .1, r * .4, 0, 4, .4), "#fffbe8")
    # a trail of dots
    for x, y, r in ((140, 176, 5), (118, 200, 3.5), (110, 140, 4)):
        a.ink(ell(x, y, r), 8, heavy=False)
        a.fill(ell(x, y, r), "#fffbe8")
    return a


# ---------- Spy Shades ----------
def platypus():
    a = new()
    R = lambda pts: move(pts, rot=-7, about=(180, 190))
    lens_l = [(40, 150), (100, 140), (164, 146), (166, 170), (156, 212), (128, 236), (84, 236), (52, 214), (38, 180)]
    lens_r = [(360 - x, y) for x, y in lens_l][::-1]
    frames, lenses = [], []
    for pts, seed in ((lens_l, 3), (lens_r, 5)):
        cx_ = sum(p[0] for p in pts) / len(pts)
        cy_ = sum(p[1] for p in pts) / len(pts)
        frames.append(R(blob([(cx_ + (x - cx_) * 1.17, cy_ + (y - cy_) * 1.22) for x, y in pts], .4, seed)))
        lenses.append(R(blob(pts, .4, seed + 1)))
    bridge = R(blob([(150, 140), (180, 132), (210, 140), (206, 160), (180, 154), (154, 160)], .3, 2))
    arms = [R(blob([(28, 144), (6, 128), (8, 112), (30, 126)], .3, 3)), R(blob([(332, 144), (354, 128), (352, 112), (330, 126)], .3, 4))]
    outline(a, arms + frames + [bridge])
    for arm in arms:
        a.fill(arm, "#24202e")
        a.ink(arm, MID_W * .8, heavy=False)
    a.fill(bridge, "#3a3346")
    a.fill(clip(bridge, R(half(180, 146, 0, True))), "#6d6488")
    a.ink(bridge, MID_W * .8, heavy=False)
    for i, (f, l) in enumerate(zip(frames, lenses)):
        a.fill(f, "#2e2a3c")
        a.fill(clip(f, R(half(180, 186, 0, True))), "#4c4664")
        band(a, R([(52 + i * 196, 134), (104 + i * 196, 126), (150 + i * 196, 132)]), 7, "#a99fd0")
        a.ink(f, MID_W, heavy=False)
        # the lens: near black, a slanted blue reflection band and a pale streak
        a.fill(l, "#14121c")
        x0 = 60 + i * 196
        a.fill(clip(l, R([(x0 + 20, 120), (x0 + 74, 120), (x0 + 20, 260), (x0 - 34, 260)])), "#33397a")
        a.fill(clip(l, R([(x0 + 40, 120), (x0 + 60, 120), (x0 + 6, 260), (x0 - 14, 260)])), "#5f7ee6")
        a.fill(clip(l, R([(x0 + 82, 120), (x0 + 92, 120), (x0 + 38, 260), (x0 + 28, 260)])), "#2a2f5e")
        band(a, R([(x0 + 70, 224), (x0 + 92, 222)]), 4, "#7fa8ff")
        a.ink(l, MID_W * .8, heavy=False)
    # hinges and screws
    for x in (32, 328):
        p = R([(x, 142)])[0]
        a.fill(ell(p[0], p[1], 5.5), "#c3ced9")
        a.ink(ell(p[0], p[1], 5.5), THIN_W, heavy=False)
    # the glint
    g = R([(104, 168)])[0]
    a.fill(star(g[0], g[1], 30, 0, 4, .16), "#ffffff")
    a.fill(ell(g[0], g[1], 5), "#ffffff")
    g2 = R([(276, 160)])[0]
    a.fill(star(g2[0], g2[1], 12, 0, 4, .2), "#cfe0ff")
    return a


# ---------- Half-time Orange ----------
def orange():
    a = new()
    wx, wy, wr = 140, 156, 104
    whole = ell(wx, wy, wr, wr * .96, 0, 1.0, 3)
    leaf = blob([(150, 56), (176, 30), (214, 22), (206, 46), (178, 64)], .4, 4)
    stem = blob([(144, 62), (146, 48), (154, 48), (156, 62)], .3, 2)
    hx, hy, hr = 222, 236, 98
    face = ell(hx, hy, hr, hr * .56, -8, .6, 5)
    bowl = blob([(hx - hr, hy + 12), (hx - hr * .8, hy + 64), (hx - 20, hy + 98), (hx + 40, hy + 92), (hx + hr * .84, hy + 46), (hx + hr, hy - 16)], .6, 7)
    outline(a, [whole, leaf, stem, bowl, face])
    # the whole orange behind
    a.fill(whole, ORANGE[1])
    a.fill(clip(whole, ell(wx - 16, wy - 18, 96, 92)), ORANGE[0])
    band(a, arc(wx, wy, wr - 16, wr * .96 - 16, 170, 250, 14), 12, ORANGE[2])
    a.fill(ell(wx - 46, wy - 52, 8, 6, -40), "#fff0cc")
    for x, y in ((100, 120), (124, 170), (170, 112), (88, 200), (186, 150), (148, 216), (112, 92), (60, 150)):
        a.fill(ell(x, y, 2.2, 1.6), ORANGE[3])
    a.fill(ell(wx + 4, wy - wr * .9, 9, 4), ORANGE[3])
    a.ink(whole, MID_W, heavy=False)
    a.fill(stem, WOOD[1])
    a.ink(stem, MID_W * .7, heavy=False)
    a.fill(leaf, "#3f9a2e")
    a.fill(clip(leaf, half(180, 40, -30, True)), "#5cc04a")
    line(a, [(160, 54), (184, 40), (208, 28)], THIN_W, "#2c6e1f")
    a.ink(leaf, MID_W, heavy=False)
    # the cut half in front: peel underneath, the juicy face on top
    a.fill(bowl, ORANGE[1])
    a.fill(clip(bowl, ell(hx - 30, hy + 20, 80, 80)), ORANGE[0])
    band(a, [(hx - hr + 10, hy + 26), (hx - 70, hy + 62), (hx - 30, hy + 84)], 9, ORANGE[2])
    for x, y in ((hx - 50, hy + 50), (hx + 10, hy + 70), (hx + 50, hy + 50), (hx - 70, hy + 30)):
        a.fill(ell(x, y, 2.2, 1.6), ORANGE[3])
    a.ink(bowl, MID_W, heavy=False)
    a.fill(face, ORANGE[0])
    pith = ell(hx, hy, hr - 8, hr * .56 - 6, -8, .4, 6)
    a.fill(pith, "#fff3d6")
    flesh = ell(hx, hy, hr - 15, hr * .56 - 11, -8, .4, 7)
    a.fill(flesh, "#ffb347")
    # ten segments, each with a light middle, split by white pith
    n = 10
    for i in range(n):
        t0, t1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        tm = (t0 + t1) / 2
        rx, ry = hr - 22, hr * .56 - 16
        c, s_ = math.cos(math.radians(-8)), math.sin(math.radians(-8))
        def E(t, k):
            u, v = rx * k * math.cos(t), ry * k * math.sin(t)
            return (hx + u * c - v * s_, hy + u * s_ + v * c)
        seg = [E(t0 + .1, .2), E(t0 + .06, .95), E(tm, 1.0), E(t1 - .06, .95), E(t1 - .1, .2)]
        seg = smooth(seg, True, 2)
        a.fill(seg, "#ffc65e")
        inner = [E(t0 + .2, .4), E(t0 + .16, .82), E(tm, .88), E(t1 - .16, .82), E(t1 - .2, .4)]
        a.fill(smooth(inner, True, 2), "#ffd98a" if math.sin(tm) < .2 else "#ffcf73")
        line(a, [E(tm - .05, .55), E(tm + .02, .75)], 2.2, "#fff6dc")
    a.fill(ell(hx, hy, 9, 6, -8), "#fff3d6")
    for i in range(n):
        t = 2 * math.pi * i / n
        c, s_ = math.cos(math.radians(-8)), math.sin(math.radians(-8))
        u, v = (hr - 14) * math.cos(t), (hr * .56 - 10) * math.sin(t)
        line(a, [(hx, hy), (hx + u * c - v * s_, hy + u * s_ + v * c)], THIN_W * .9, "#f0d8a8", ends=(.4, .8))
    # juice shine on the face
    band(a, arc(hx, hy, hr - 30, hr * .56 - 22, 200, 250, 8, -8), 5, "#fff6dc")
    a.ink(face, MID_W, heavy=False)
    # a drop of juice running down
    d = (hx + 70, hy + 34)
    dp = smooth([(d[0], d[1] - 4, 1), (d[0] + 7, d[1] + 12), (d[0], d[1] + 20), (d[0] - 7, d[1] + 12)])
    a.fill(dp, "#ffd98a")
    a.ink(dp, THIN_W * 1.2, heavy=False)
    return a


# ---------- Broken VAR Screen ----------
def var_screen():
    a = new()
    R = lambda pts: move(pts, rot=-7, about=(180, 150))
    box = R(blob([(50, 46, 1), (310, 46, 1), (316, 236, 1), (44, 236, 1)], .6, 3))
    scr = R(blob([(72, 66, 1), (288, 66, 1), (292, 214, 1), (68, 214, 1)], .4, 5))
    pole = [(172, 232), (188, 232), (190, 292), (170, 292)]
    legs = [blob([(176, 286), (184, 286), (120, 340), (106, 334)], .3, 2), blob([(176, 286), (184, 286), (254, 334), (240, 340)], .3, 3),
            blob([(176, 286), (184, 286), (184, 330), (176, 330)], .3, 4)]
    cable = smooth([(R([(300, 220)])[0]), (318, 264), (302, 300), (326, 326)], False, 2)
    outline(a, [box, pole] + legs)
    a.ink(cable, OUT_W * .7, closed=False, heavy=False)
    # the stand
    for l in legs:
        a.fill(l, "#4a4558")
        a.ink(l, MID_W * .8, heavy=False)
    a.fill(pole, "#6d6488")
    a.fill(clip(pole, [(181, 200), (200, 200), (200, 300), (181, 300)]), "#4a4558")
    a.ink(pole, MID_W * .8, heavy=False)
    a.fill(ell(180, 288, 14, 7), "#3a3346")
    a.ink(ell(180, 288, 14, 7), THIN_W, heavy=False)
    a.brush(cable, 4, "#3a3346", ends=(1, 1), amp=.1)
    # the case
    a.fill(box, "#3a3346")
    a.fill(clip(box, R(half(180, 140, 0, True))), "#4a4558")
    band(a, R([(64, 58), (180, 54), (296, 58)]), 5, "#7d7398")
    for x in (96, 112, 128):              # vents
        line(a, R([(x, 222), (x + 8, 222)]), THIN_W, "#1f1b29")
    p = R([(286, 226)])[0]
    a.fill(ell(p[0], p[1], 5), "#e2463b")
    a.fill(ell(p[0] - 1.4, p[1] - 1.4, 2), "#ffb3a6")
    a.ink(box, MID_W, heavy=False)
    # the screen: dead blue with scan lines, VAR in pale cyan
    a.fill(scr, "#1c4a5e")
    a.fill(clip(scr, R(half(180, 150, -4, True))), "#24617a")
    for y in range(76, 212, 9):
        line(a, R([(76, y), (284, y)]), 1.4, "#2f7590", ends=(.6, .6), amp=.1)
    glow = "#9ff5ea"
    letters = [[(104, 104), (124, 164), (144, 104)],
               [(158, 164), (178, 104), (198, 164)], [(166, 142), (190, 142)],
               [(214, 164), (214, 104), (240, 104), (250, 116), (244, 130), (216, 134)], [(228, 134), (252, 164)]]
    for st in letters:
        a.brush(R(st), 13, "#123444", ends=(.9, .9), amp=.1)
    for st in letters:
        a.brush(R(st), 7, glow, ends=(.9, .9), amp=.1)
    # the crack: a star of splits from the hit, with a broken ring
    hit = R([(262, 176)])[0]
    shards = [R(blob([(262, 176), (290, 140), (292, 178)], .3, 2)), R(blob([(262, 176), (226, 212), (270, 212)], .3, 3))]
    for sh in shards:
        a.fill(clip(sh, scr), "#3b8ba8")
    rays = [(290, 100), (292, 196), (240, 212), (150, 206), (190, 168), (238, 120), (280, 70)]
    for x, y in rays:
        q = R([(x, y)])[0]
        mid = ((hit[0] + q[0]) / 2 + (q[1] - hit[1]) * .06, (hit[1] + q[1]) / 2 - (q[0] - hit[0]) * .06)
        line(a, [hit, mid, q], 3.6, INK, ends=(.9, .2))
        line(a, [hit, mid, q], 1.6, "#e8fbff", ends=(.9, .2))
    ring = [R([(262 + math.cos(t) * 24, 176 + math.sin(t) * 20)])[0] for t in [i * .45 for i in range(15)]]
    for i in range(0, 14, 2):
        line(a, [ring[i], ring[i + 1]], 2.2, "#e8fbff", ends=(.6, .6))
    a.fill(ell(hit[0], hit[1], 6), INK)
    a.ink(scr, MID_W, heavy=False)
    # sparks out of the broken corner
    for x, y, r in ((322, 50, 14), (300, 22, 8)):
        sp = star(x, y, r, 0, 4, .3)
        a.ink(sp, OUT_W * .6, heavy=False)
        a.fill(sp, GOLD[0])
        a.fill(star(x, y, r * .4, 0, 4, .4), "#fff6c8")
    # a wisp of smoke
    sm = [(290, 40), (284, 22), (296, 10), (288, -2)]
    a.brush(smooth(sm, False, 2), 13, INK, ends=(.8, .3), amp=.2)
    a.brush(smooth(sm, False, 2), 7, "#c3bfd0", ends=(.8, .3), amp=.2)
    return a


# ======================================================================================
# The six new relics (rarer ones). Same ink rules as above.
WATER = ("#7fd0f5", "#3f95c9", "#d8f4ff", "#25628f")
SPONGE = ("#ffd447", "#d9a514", "#fff2a0", "#a8790a")
FUR = ("#ecd3ae", "#c9a273", "#fff3dc", "#8f6a45")
RUST = ("#b85a2a", "#7e3518", "#e08a4e", "#53210d")
SKY = ("#3f86e6", "#2556ad", "#8cc0ff", "#173a7a")
KITG = ("#2fae6a", "#1d7a47", "#6ad79a", "#11502d")


def ring_stroke(a, pts, w, pal, closed=True, lit_from=None):
    """A round metal wire along pts: ink, shade, main and a light line on its lit part."""
    a.ink(pts, w + 2 * MID_W, INK, closed, heavy=False)
    a.ink(pts, w, pal[1], closed, heavy=False)
    if lit_from:
        i0, i1 = lit_from
        a.brush(pts[i0:i1], w * .62, pal[0], ends=(.2, .2), amp=.1)
        a.brush(pts[i0 + (i1 - i0) // 4:i1 - (i1 - i0) // 4], w * .26, pal[2], ends=(.2, .2), amp=.1)


# ---------- Lucky Rabbit's Foot ----------
def rabbit_foot():
    a = new()
    R = lambda pts: move(pts, rot=-24, about=(180, 200))
    furb = R(shag([(140, 138), (128, 180), (118, 226), (116, 262), (124, 290), (146, 308), (164, 306), (178, 318), (194, 316),
                   (210, 308), (226, 306), (244, 290), (250, 260), (246, 220), (238, 178), (222, 138)], 9, 19, 4, .7))
    toes = [(150, 300, 10), (178, 310, 3), (206, 304, -6), (230, 288, -18)]
    cap = R(blob([(130, 104, 1), (230, 104, 1), (234, 142), (180, 150), (126, 142)], .4, 5))
    cap_top = R(ell(180, 104, 50, 11))
    eye_ = R(ell(180, 84, 12, 15))
    rc = R([(178, 48)])[0]
    ring = ell(rc[0], rc[1], 36, 31, -24, .2, 2)
    outline(a, [furb, cap])
    a.ink(eye_, 8 + OUT_W, heavy=False)
    a.ink(ring, 10 + OUT_W, heavy=False)
    # the key ring, behind the eyelet
    n = len(ring)
    ring_stroke(a, ring, 10, GOLD, lit_from=(int(n * .4), int(n * .72)))
    a.ink(ring[int(n * .45):int(n * .95)], 2.2, GOLD[3], closed=False, heavy=False)   # the second coil
    # the fur: soft brown, shade down the right and the toes, light down the left
    a.fill(furb, FUR[1])
    a.fill(clip(furb, R(ell(166, 208, 72, 108))), FUR[0])
    band(a, R([(140, 170), (134, 216), (140, 262)]), 16, FUR[2])
    band(a, R([(234, 190), (236, 236), (226, 280)]), 10, FUR[3])
    # the paw: a darker tip with toe splits
    a.fill(clip(furb, R(half(180, 284, 0, False))), FUR[3])
    a.fill(clip(clip(furb, R(half(180, 284, 0, False))), R(ell(170, 290, 60, 18))), FUR[1])
    rnd = __import__("random").Random(7)
    for i in range(40):
        x, y = 136 + rnd.random() * 92, 156 + rnd.random() * 120
        if (x - 180) ** 2 / 50 ** 2 + (y - 220) ** 2 / 78 ** 2 > 1:
            continue
        col = FUR[3] if x > 198 else FUR[1]
        line(a, R([(x - 3, y - 7), (x, y), (x + 4, y + 5)]), THIN_W * .9, col, ends=(.2, .7), amp=.1, seed=i)
    for x in (164, 192, 216):
        line(a, R([(x - 2, 284), (x, 296), (x - 1, 308)]), MID_W * .7, INK, ends=(.2, .9))
    a.ink(furb, MID_W, heavy=False)
    # little dark claws out of the toes
    for x, y, ang in toes:
        c = R(move(blob([(x - 5, y - 4), (x + 5, y - 4), (x + 3, y + 6), (x, y + 13, 1), (x - 3, y + 6)], .2, 3), rot=ang, about=(x, y)))
        a.ink(c, MID_W * 1.3, heavy=False)
        a.fill(c, "#4a4258")
        a.fill(R([(x - 1.5, y - 2), (x + 1, y - 2), (x, y + 7)]), "#9a90b0")
    # the gold cap with crimped edge
    a.fill(cap, GOLD[1])
    a.fill(clip(cap, R(half(196, 0, 90, False))), GOLD[0])
    a.fill(clip(cap, R([(140, 90), (152, 90), (152, 160), (140, 160)])), GOLD[2])
    a.fill(clip(cap, R([(214, 90), (240, 90), (240, 160), (214, 160)])), GOLD[3])
    for x in range(136, 230, 12):
        line(a, R([(x, 132), (x + 1, 144)]), THIN_W, GOLD[3], ends=(.5, .5), seed=x)
    line(a, R([(128, 124), (180, 132), (232, 124)]), MID_W * .7, INK, ends=(.5, .5))
    a.ink(cap, MID_W, heavy=False)
    a.fill(cap_top, GOLD[3])
    a.fill(R(ell(180, 104, 40, 7)), GOLD[1])
    a.ink(cap_top, THIN_W * 1.2, heavy=False)
    # the eyelet, over the ring where it passes through
    m = len(eye_)
    ring_stroke(a, eye_, 8, GOLD, lit_from=(int(m * .35), int(m * .7)))
    glint(a, *R([(150, 116)])[0], 9)
    return a


# ---------- Magic Sponge ----------
def magic_sponge():
    a = new()
    R = lambda pts: move(pts, rot=-9, about=(160, 150))
    F = [(46, 124), (214, 124), (214, 214), (46, 214)]          # front face
    T = [(46, 124), (92, 86), (262, 86), (214, 124)]            # top face
    S = [(214, 124), (262, 86), (262, 176), (214, 214)]         # side face
    body = R(wobble(smooth([(46, 124, 1), (92, 84, 1), (262, 84, 1), (264, 176, 1), (214, 216, 1), (46, 214, 1)], True, 2), 1.4, 6))
    # the physio bucket, low on the right
    bc, br = (262, 254), (70, 18)
    bucket_body = wobble([(bc[0] + br[0], bc[1])] + arc(bc[0], 328, 54, 13, 0, 180, 30) + [(bc[0] - br[0], bc[1])] + arc(*bc, *br, 180, 360, 30), .6, 3)
    rim = ell(*bc, *br, 0, .4, 4)
    handle = smooth([(bc[0] - 66, bc[1] + 6), (bc[0] - 52, 206), (bc[0], 190), (bc[0] + 52, 206), (bc[0] + 66, bc[1] + 6)], False, 2)
    drips = [(112, 234, 6), (152, 250, 7.5), (226, 232, 6.5), (84, 260, 5)]
    splash = []
    for i, (x, y, r, ang) in enumerate(((226, 228, 9, -30), (250, 222, 7, -8), (290, 222, 8, 18), (312, 232, 6, 40))):
        splash.append(move(smooth([(x, y - r * 1.7, 1), (x + r * .8, y), (x, y + r * .9), (x - r * .8, y)]), rot=ang, about=(x, y)))
    outline(a, [bucket_body, rim, body])
    a.ink(handle, 7 + OUT_W, closed=False, heavy=False)
    for x, y, r in drips:
        a.ink(move(smooth([(x, y - r * 1.7, 1), (x + r * .8, y), (x, y + r * .9), (x - r * .8, y)]), about=(x, y)), OUT_W * .7, heavy=False)
    for s in splash:
        a.ink(s, OUT_W * .7, heavy=False)
    # the bucket: white tin with a red cross
    a.brush(handle, 7, TIN[1], ends=(1, 1), amp=.1)
    a.brush(handle[8:-30], 2.6, TIN[2], ends=(.3, .3), amp=.1)
    a.fill(bucket_body, "#f4f1ea")
    a.fill(clip(bucket_body, half(bc[0] + 26, 0, 90, True)), "#cbc6d6")
    a.fill(clip(bucket_body, half(bc[0] + 46, 0, 90, True)), "#9e98b0")
    a.fill(clip(bucket_body, [(bc[0] - 56, 200), (bc[0] - 44, 200), (bc[0] - 42, 340), (bc[0] - 54, 340)]), "#ffffff")
    cx, cy = bc[0] - 6, 294
    cross = [(cx - 8, cy - 22), (cx + 8, cy - 22), (cx + 8, cy - 8), (cx + 22, cy - 8), (cx + 22, cy + 8), (cx + 8, cy + 8),
             (cx + 8, cy + 22), (cx - 8, cy + 22), (cx - 8, cy + 8), (cx - 22, cy + 8), (cx - 22, cy - 8), (cx - 8, cy - 8)]
    cross = wobble(cross, .3, 5)
    a.fill(cross, RUBY[0])
    a.fill(clip(cross, half(cx + 4, 0, 90, True)), RUBY[1])
    a.ink(cross, THIN_W * 1.2, heavy=False)
    line(a, arc(bc[0], 286, 64, 16, 10, 170, 24), THIN_W * 1.2, "#9e98b0", ends=(.3, .3))
    a.ink(bucket_body, MID_W, heavy=False)
    a.fill(rim, TIN[2])
    inside = ell(bc[0], bc[1] + 1, br[0] - 7, br[1] - 5)
    a.fill(inside, WATER[1])
    a.fill(ell(bc[0] - 6, bc[1] + 2, br[0] - 18, br[1] - 9), WATER[0])
    for k, rr in enumerate((20, 34)):           # rings where the drops land
        a.ink(ell(bc[0] - 20, bc[1] + 2, rr, rr * .26), THIN_W, WATER[2], heavy=False)
    a.ink(inside, THIN_W * 1.3, heavy=False)
    a.ink(rim, MID_W, heavy=False)
    for x, y, r in drips:
        d = move(smooth([(x, y - r * 1.7, 1), (x + r * .8, y), (x, y + r * .9), (x - r * .8, y)]), about=(x, y))
        a.fill(d, WATER[0])
        a.fill(clip(d, half(x + r * .2, 0, 90, True)), WATER[1])
        a.fill(ell(x - r * .3, y - r * .1, r * .28, r * .4), "#ffffff")
    for s in splash:
        a.fill(s, WATER[0])
        a.ink(s, THIN_W, heavy=False)
    # the sponge: front face lit, top face lightest, side face in shade, all of it full of holes
    fp, tp, sp = R(F), R(T), R(S)
    a.fill(body, SPONGE[0])
    a.fill(clip(body, tp), SPONGE[2])
    a.fill(clip(body, sp), SPONGE[1])
    a.fill(clip(body, R([(46, 178), (214, 178), (214, 230), (46, 230)])), "#f2be2c")   # wetter at the bottom
    a.fill(clip(body, R([(214, 170), (262, 136), (262, 230), (214, 230)])), "#c4900c")
    band(a, R([(60, 140), (60, 196)]), 9, SPONGE[2])
    rnd = __import__("random").Random(11)
    holes = []
    for face, n_, (x0, x1, y0, y1), sq in ((F, 22, (54, 206, 132, 206), (1, 1)), (T, 12, (0, 1, 0, 1), (1, .45)), (S, 8, (0, 1, 0, 1), (.45, 1))):
        for i in range(n_):
            if face is F:
                x, y = x0 + rnd.random() * (x1 - x0), y0 + rnd.random() * (y1 - y0)
            else:
                u, v = .14 + rnd.random() * .72, .18 + rnd.random() * .64
                p0, p1, p3 = face[0], face[1], face[3]
                if face is T:
                    p0, p1, p3 = (52, 120), (96, 90), (208, 120)
                    x = p0[0] + (p3[0] - p0[0]) * u + (p1[0] - p0[0]) * v
                    y = p0[1] + (p3[1] - p0[1]) * u + (p1[1] - p0[1]) * v
                else:
                    x = 218 + 40 * u
                    y = 128 - 34 * u + 80 * v
            r = 3 + rnd.random() * 5.5
            if any(math.dist((x, y), h) < r + hr + 3 for h, hr in holes):
                continue
            holes.append(((x, y), r))
            q = R([(x, y)])[0]
            deep = SPONGE[3] if face is not T else SPONGE[1]
            a.fill(ell(q[0], q[1], r * sq[0], r * sq[1] * .85, -9), deep)
            a.fill(ell(q[0] + r * .2, q[1] + r * .3, r * sq[0] * .55, r * sq[1] * .4, -9), SPONGE[2] if face is not S else SPONGE[0])
    line(a, R([(46, 124), (130, 126), (214, 124)]), MID_W * .8, INK, ends=(.4, .4))
    line(a, R([(214, 124), (216, 170), (214, 214)]), MID_W * .8, INK, ends=(.4, .4))
    line(a, R([(214, 124), (240, 104), (262, 86)]), MID_W * .7, INK, ends=(.4, .6))
    a.ink(body, MID_W, heavy=False)
    # magic: two sparkles
    for x, y, r in ((300, 50, 20), (40, 70, 12)):
        s = star(x, y, r, 0, 4, .3)
        a.ink(s, OUT_W * .55, heavy=False)
        a.fill(s, "#bff3ff")
        a.fill(star(x - r * .08, y - r * .08, r * .45, 0, 4, .4), "#ffffff")
    return a


# ---------- Captain's Armband ----------
def captain_armband():
    a = new()
    R = lambda pts: move(pts, rot=-12, about=(180, 190))
    cx, top, h, rx, ry, th = 180, 112, 100, 140, 70, 13
    rxh, ryh = rx - th, ry - th * .8

    def E(x0, y0, ax, ay, t0, t1, n=60):
        return arc(x0, y0, ax, ay, t0, t1, n)
    outer = R(wobble(E(cx, top, rx, ry, 180, 360) + E(cx, top + h, rx, ry, 0, 180), .6, 3))
    hole = R(E(cx, top, rxh, ryh, 0, 360, 80))
    # what shows of the inside of the back wall: under the hole's top edge, down to the band's
    # own lower edge or the front wall, whichever comes first; the rest of the hole is see-through
    up, low = [], []
    for i in range(61):
        x = -rxh + 2 * rxh * i / 60
        k = math.sqrt(max(0, 1 - (x / rxh) ** 2))
        up.append((cx + x, top - ryh * k))
        low.append((cx + x, min(top - ryh * k + h, top + ryh * k)))
    wall = R(up + low[::-1])
    see = [(p[0], p[1]) for p in low if True]
    lens_top = [(cx + (-rxh + 2 * rxh * i / 60), top - ryh * math.sqrt(max(0, 1 - ((-rxh + 2 * rxh * i / 60) / rxh) ** 2)) + h) for i in range(61)]
    lens = R([p for p in lens_top if p[1] < top + ryh * math.sqrt(max(0, 1 - ((p[0] - cx) / rxh) ** 2))])
    lens_low = R([(cx + x, top + ryh * math.sqrt(max(0, 1 - (x / rxh) ** 2))) for x in [p[0] - cx for p in
                  [q for q in lens_top if q[1] < top + ryh * math.sqrt(max(0, 1 - ((q[0] - cx) / rxh) ** 2))]]])
    front = R(E(cx, top + h, rx, ry, 0, 180) + E(cx, top, rx, ry, 180, 0))
    rim_back = R(E(cx, top, rx, ry, 180, 360) + E(cx, top, rxh, ryh, 360, 180))
    rim_front = R(E(cx, top, rx, ry, 0, 180) + E(cx, top, rxh, ryh, 180, 0))
    zaps = []
    for x, y, k, rot in ((322, 60, 1.0, 20), (44, 296, .8, 200)):
        zaps.append(move([(x - 6, y - 22), (x + 10, y - 22), (x + 2, y - 4), (x + 12, y - 4), (x - 8, y + 24), (x - 2, y + 4), (x - 12, y + 4)], rot=rot - 20, about=(x, y), k=k))
    outline(a, [outer] + zaps)
    # the back of the band: its top edge, and its inside
    a.fill(rim_back, SKY[0])
    a.fill(wall, SKY[3])
    a.fill(clip(wall, R(half(cx - 40, 0, 90, True))), "#0f2a5c")
    a.ink(rim_back, MID_W * .8, heavy=False)
    if len(lens) > 2:   # the see-through gap gets an edge so the hole reads
        a.ink(lens + lens_low[::-1], MID_W, heavy=False)
    # the front: a cylinder lit from the left
    a.fill(front, SKY[1])
    a.fill(clip(front, R(half(cx + 56, 0, 90, False))), SKY[0])
    a.fill(clip(front, R([(cx - 120, 0), (cx - 100, 0), (cx - 100, 400), (cx - 120, 400)])), SKY[2])
    a.fill(clip(front, R(half(cx + 112, 0, 90, True))), SKY[3])
    # stitching along both edges
    for y0 in (top + 12, top + h - 10):
        pts = R(E(cx, y0, rx - 6, ry, 8, 172, 60))
        for i in range(0, 58, 2):
            line(a, [pts[i], pts[i + 1]], THIN_W, "#cfe3ff" if pts[i][0] < cx + 50 else SKY[2], ends=(.7, .7), amp=.05)
    # the top edge of the front, in the light
    a.fill(rim_front, SKY[2])
    a.fill(clip(rim_front, R(half(cx + 56, 0, 90, True))), SKY[0])
    a.ink(rim_front, MID_W * .8, heavy=False)
    # the big C
    ccx, ccy, cr = 144, top + ry * .97 + h * .5, 30
    C = R([(ccx + cr * math.cos(math.radians(t)), ccy + cr * 1.08 * math.sin(math.radians(t))) for t in range(48, 315, 6)])
    a.brush(C, 30, INK, ends=(.9, .9), amp=.2, seed=2)
    a.brush(C, 19, "#fff7e2", ends=(.9, .9), amp=.2, seed=2)
    a.brush(C[12:30], 5, "#ffffff", ends=(.3, .3), amp=.1)
    a.brush(C[2:10], 6, "#cfd6ea", ends=(.3, .6), amp=.1)
    # the stitched lightning bolt
    bx, by = 226, ccy - 4
    bolt = R(wobble([(bx - 4, by - 32), (bx + 20, by - 32), (bx + 8, by - 6), (bx + 22, by - 6), (bx - 12, by + 36), (bx - 2, by + 4), (bx - 16, by + 4)], .3, 8))
    a.ink(bolt, MID_W * 1.4, heavy=False)
    a.fill(bolt, "#ffd84a")
    a.fill(clip(bolt, R(half(bx + 2, by, 70, True))), "#f0a91c")
    inner_b = move(bolt, about=R([(bx + 2, by + 2)])[0], k=.66)
    for i in range(len(inner_b)):
        p, q = inner_b[i], inner_b[(i + 1) % len(inner_b)]
        L = math.dist(p, q)
        for k in range(int(L / 6)):
            t0, t1 = k * 6 / L, (k * 6 + 3.4) / L
            line(a, [(p[0] + (q[0] - p[0]) * t0, p[1] + (q[1] - p[1]) * t0), (p[0] + (q[0] - p[0]) * t1, p[1] + (q[1] - p[1]) * t1)], THIN_W * .8, "#9e5a05", ends=(.7, .7), amp=.05)
    a.ink(front, MID_W, heavy=False)
    # zaps of speed
    for z in zaps:
        a.fill(z, "#ffd84a")
        a.fill(clip(z, half(z[0][0], z[0][1], 60, True)), "#f0a91c")
    return a


# ---------- Spare Kit ----------
def spare_kit():
    a = new()
    shirt = wobble(smooth([(146, 98, 1), (180, 128), (214, 98, 1), (270, 114), (306, 140), (334, 196, 1), (284, 222, 1), (266, 196),
                           (268, 320, 1), (180, 330), (92, 320, 1), (94, 196), (76, 222, 1), (26, 196, 1), (54, 140), (90, 114)], True, 2), .8, 5)
    hook = smooth([(180, 104), (180, 66), (182, 44), (200, 30), (218, 40), (216, 60), (202, 66)], False, 2)
    patch = ell(226, 172, 26, 26, 0, .4, 3)
    tag_string = smooth([(186, 60), (132, 64), (104, 76)], False, 2)
    tag = move(blob([(78, 64, 1), (112, 72, 1), (106, 108, 1), (70, 100, 1)], .4, 7), rot=0)
    outline(a, [shirt, tag])
    a.ink(hook, 7 + OUT_W, closed=False, heavy=False)
    a.ink(tag_string, OUT_W * .5, closed=False, heavy=False)
    # the hanger hook, and a little paper tag
    a.brush(hook, 7, TIN[1], ends=(1, .8), amp=.1)
    a.brush(hook[:len(hook) // 2], 2.6, TIN[2], ends=(.3, .3), amp=.1)
    a.brush(tag_string, 2.4, PAPER[1], ends=(1, 1), amp=.1)
    a.fill(tag, PAPER[0])
    a.fill(clip(tag, half(92, 0, 80, True)), PAPER[1])
    a.ink(ell(102, 78, 3.4), THIN_W, heavy=False)
    for s in (1, -1):        # swap arrows drawn on the tag too
        line(a, [(80, 86 + s * 6), (98, 86 + s * 6)], THIN_W, RUBY[1] if s > 0 else SKY[1], ends=(.8, .8))
    a.ink(tag, MID_W * .8, heavy=False)
    # the shirt: green with a wide cream stripe down the middle, shade to the right and in the folds
    a.fill(shirt, KITG[1])
    a.fill(clip(shirt, half(232, 0, 96, False)), KITG[0])
    a.fill(clip(shirt, [(156, 100), (204, 100), (204, 340), (156, 340)]), "#fff3d6")
    a.fill(clip(shirt, [(186, 100), (204, 100), (204, 340), (186, 340)]), "#e3cf9f")
    band(a, [(78, 140), (110, 126), (140, 120)], 9, KITG[2])
    band(a, [(110, 170), (108, 240), (112, 300)], 9, KITG[2])
    # sleeves: cuffs and the fold at the shoulder
    for s in (1, -1):
        x0 = 180 + s * 154
        cuff = [(180 + s * 154, 196), (180 + s * 104, 222), (180 + s * 98, 210), (180 + s * 146, 184)]
        a.fill(clip(shirt, cuff if s < 0 else cuff[::-1]), "#fff3d6")
        line(a, [(180 + s * 146, 184), (180 + s * 98, 208)], MID_W * .7, INK, ends=(.5, .5))
        line(a, [(180 + s * 90, 116), (180 + s * 86, 160), (180 + s * 86, 196)], MID_W * .8, INK, ends=(.3, .8))
    a.fill(clip(shirt, half(180, 0, 90, True)) and [], "#000")
    # folds hanging from the hanger
    for pts, col in (([(120, 228), (132, 270), (126, 314)], KITG[3]), ([(238, 234), (232, 276), (240, 316)], KITG[3]),
                     ([(170, 150), (176, 200)], "#c5aa76"), ([(146, 330), (150, 310)], KITG[3])):
        line(a, pts, THIN_W * 1.2, col, ends=(.2, .6))
    # the collar: a cream V with its shade inside
    collar = smooth([(140, 100, 1), (180, 136, 1), (220, 100, 1), (210, 98), (180, 120), (150, 98)], True, 2)
    neck = smooth([(150, 98, 1), (180, 120, 1), (210, 98, 1), (180, 92)], True, 2)
    a.fill(neck, KITG[3])
    a.fill(clip(neck, half(180, 96, 0, True)), "#4a3a2a")
    a.fill(collar, "#fff3d6")
    a.fill(clip(collar, half(180, 0, 90, True)), "#e3cf9f")
    a.ink(collar, MID_W * .8, heavy=False)
    # the swap patch on the chest: a round badge with two arrows chasing each other
    a.fill(patch, "#fff7e2")
    a.fill(clip(patch, half(226, 172, 40, False)), "#e8dcc0")
    for k, col in ((0, RUBY), (1, SKY)):
        t0 = 200 + 180 * k
        pts = [(226 + 15 * math.cos(math.radians(t)), 172 + 15 * math.sin(math.radians(t))) for t in range(t0, t0 + 130, 10)]
        a.brush(pts, 9, INK, ends=(.9, .9), amp=.1)
        a.brush(pts, 5, col[0], ends=(.9, .9), amp=.1)
        ex, ey = pts[-1]
        ang = math.radians(t0 + 130 + 90)
        head = [(ex + math.cos(ang) * 10, ey + math.sin(ang) * 10), (ex + math.cos(ang + 2.2) * 8, ey + math.sin(ang + 2.2) * 8),
                (ex + math.cos(ang - 2.2) * 8, ey + math.sin(ang - 2.2) * 8)]
        a.ink(head, 4, heavy=False)
        a.fill(head, col[0])
    for i in range(0, 36, 2):                                  # its stitched edge
        t0, t1 = 6.283 * i / 36, 6.283 * (i + 1) / 36
        line(a, [(226 + 22 * math.cos(t0), 172 + 22 * math.sin(t0)), (226 + 22 * math.cos(t1), 172 + 22 * math.sin(t1))], THIN_W * .8, "#b08f4e", ends=(.7, .7), amp=.05)
    a.ink(patch, MID_W * .8, heavy=False)
    # a number on the stripe, half hidden by the fold
    a.ink(shirt, MID_W, heavy=False)
    return a


# ---------- Rusty Trophy ----------
def rusty_trophy():
    a = new()
    cup_w = [(70, 78, 1), (290, 78, 1), (282, 140), (250, 192), (204, 216), (156, 216), (110, 192), (78, 140)]
    cup = wobble(smooth(cup_w, True, 2), .6, 3)
    window = smooth(cup_w, True, 3)
    rim = ell(180, 78, 110, 20, 0, .4, 4)
    inside = ell(180, 80, 98, 13, 0, .3, 5)
    stem = blob([(160, 212), (200, 212), (190, 246), (196, 262, 1), (164, 262, 1), (170, 246)], .4, 6)
    knob = ell(180, 240, 24, 9, 0, .3, 7)
    base = blob([(112, 262, 1), (248, 262, 1), (262, 334, 1), (98, 334, 1)], .6, 8)
    lid = blob([(112, 262, 1), (248, 262, 1), (252, 276, 1), (108, 276, 1)], .3, 9)
    handles = []
    for s, sag in ((-1, 0), (1, 14)):          # the right one hangs loose
        pts = [(180 + s * 104, 96), (180 + s * 150, 84 + sag * .4), (180 + s * 166, 120 + sag), (180 + s * 140, 166 + sag), (180 + s * 92, 176)]
        handles.append(Ribbon(pts, lambda t: (9, 9)))
    hpolys = [wobble(h.poly(120), .4, 3 + i) for i, h in enumerate(handles)]
    outline(a, hpolys + [cup, rim, stem, base])
    # handles: rusty brass tubes
    for i, (h, p) in enumerate(zip(handles, hpolys)):
        a.fill(p, RUST[1])
        a.fill(h.region(0, 1, -1, .1), "#c98a3a" if i == 0 else RUST[0])
        band(a, [h.P(t, -.45) for t in (.15, .35, .55)], 4, GOLD[2])
        a.ink(p, MID_W, heavy=False)
    # a cobweb in the loose handle
    hx, hy = 180 + 132, 130
    for ang in (-70, -10, 50, 110):
        line(a, [(hx, hy), (hx + 24 * math.cos(math.radians(ang)), hy + 24 * math.sin(math.radians(ang)))], 1.6, "#6d6488", ends=(.8, .8), amp=.05)
    for rr in (8, 15):
        line(a, arc(hx, hy, rr, rr, -70, 110, 8), 1.6, "#6d6488", ends=(.8, .8), amp=.05)
    # the base: dark wood with a little plaque
    a.fill(base, WOOD[1])
    a.fill(clip(base, half(206, 0, 96, False)), WOOD[0])
    a.fill(clip(base, [(118, 250), (132, 250), (122, 340), (108, 340)]), WOOD[2])
    for y in (296, 318):
        line(a, [(124, y), (170, y + 2), (210, y - 1)], THIN_W, WOOD[3], ends=(.2, .6))
    pl = blob([(146, 288, 1), (214, 288, 1), (212, 316, 1), (148, 316, 1)], .3, 3)
    a.fill(pl, "#9a8a5a")
    a.fill(clip(pl, half(196, 0, 90, True)), "#73653d")
    line(a, [(156, 296), (186, 296)], 2.2, "#c9b98a")
    line(a, [(156, 306), (200, 306)], 2.2, "#c9b98a")
    a.fill(ell(206, 310, 7, 4), RUST[0])
    a.ink(pl, THIN_W * 1.2, heavy=False)
    a.ink(base, MID_W, heavy=False)
    a.fill(lid, WOOD[3])
    a.fill(clip(lid, half(180, 0, 90, False)), WOOD[1])
    a.ink(lid, MID_W * .8, heavy=False)
    # stem and knob
    a.fill(stem, RUST[1])
    a.fill(clip(stem, half(182, 0, 90, False)), "#c98a3a")
    a.ink(stem, MID_W, heavy=False)
    a.fill(knob, GOLD[1])
    a.fill(clip(knob, half(184, 0, 90, False)), GOLD[0])
    a.fill(ell(168, 237, 6, 2.6), GOLD[2])
    a.ink(knob, MID_W * .8, heavy=False)
    # the cup: old brass, light on the left, eaten by rust
    a.fill(cup, GOLD[1])
    a.fill(clip(cup, ell(150, 110, 110, 104)), GOLD[0])
    a.fill(clip(cup, [(96, 60), (114, 60), (130, 230), (112, 230)]), GOLD[2])
    a.fill(clip(cup, half(250, 0, 100, True)), GOLD[3])
    # rust: ragged patches creeping up from the bottom and the right, pitted inside
    for x, y, rx_, ry_, seed in ((196, 196, 70, 30, 1), (262, 128, 34, 60, 2), (112, 150, 18, 24, 3), (226, 92, 22, 12, 4)):
        spot = clip(wobble(ell(x, y, rx_, ry_, 0), 4.5, seed), window)
        a.fill(spot, RUST[0])
        a.fill(clip(spot, half(x + rx_ * .1, y + ry_ * .3, 12, False)), RUST[1])
        a.fill(clip(spot, ell(x - rx_ * .3, y - ry_ * .35, rx_ * .45, ry_ * .35)), RUST[2])
    rnd = __import__("random").Random(5)
    for k in range(26):
        x, y = rnd.uniform(130, 280), rnd.uniform(120, 214)
        if not (190 - 70 < x < 190 + 70 and 180 < y) and not (x > 236):
            continue
        p = clip(ell(x, y, rnd.uniform(1.8, 3.4), rnd.uniform(1.4, 2.6)), window)
        a.fill(p, RUST[3])
    clip_streak = clip(wobble([(204, 96), (222, 96), (226, 200), (214, 214), (204, 200)], 1.6, 7), window)
    a.fill(clip_streak, RUST[1])
    for x, y in ((92, 176), (126, 196), (150, 120), (280, 96)):     # flecks
        a.fill(ell(x, y, 3, 2.2), RUST[0])
    # the dent
    band(a, arc(132, 128, 18, 13, 170, 290, 12, -20), 6, GOLD[1])
    line(a, arc(132, 128, 20, 15, 160, 300, 12, -20), THIN_W * 1.3, GOLD[3])
    line(a, arc(133, 129, 21, 16, -20, 100, 12, -20), THIN_W * 1.4, "#fff3c0")
    # the crack, from the rim down
    crack = [(214, 84), (208, 104), (218, 120), (209, 140), (216, 158), (210, 176)]
    a.brush(crack, 6, INK, ends=(1, .1), amp=.1)
    line(a, [(p[0] + 3, p[1] + 1) for p in crack[:4]], 1.6, "#ffe6a8", ends=(.6, .2), amp=.05)
    line(a, [(210, 138), (198, 146)], THIN_W, INK, ends=(.8, .1))
    a.ink(cup, MID_W, heavy=False)
    # rim and the dark inside, a rust stain running over the lip
    a.fill(rim, GOLD[0])
    a.fill(clip(rim, half(230, 0, 90, True)), GOLD[1])
    a.fill(inside, "#3a2414")
    a.fill(clip(inside, half(180, 84, 0, False)), "#5a3a1e")
    a.ink(inside, THIN_W * 1.2, heavy=False)
    drip = blob([(240, 88), (252, 88), (254, 114), (248, 122), (242, 114)], .3, 3)
    a.fill(drip, RUST[0])
    a.ink(drip, THIN_W, RUST[3], heavy=False)
    a.ink(rim, MID_W, heavy=False)
    # still shiny in spots
    glint(a, 104, 92, 14)
    glint(a, 150, 196, 8)
    glint(a, 60, 140, 9, "#ffe08a")
    return a


# ---------- Golden Boot ----------
def golden_boot():
    a = new()
    R = lambda pts: move(pts, rot=-14, about=(190, 200))
    boot = R(wobble(smooth([(84, 108, 1), (148, 100, 1), (162, 128), (204, 150), (262, 170), (308, 190), (322, 214), (310, 236, 1),
                            (230, 240), (150, 240), (82, 238, 1), (66, 210), (68, 160)], True, 2), .7, 4))
    sole = R(wobble(smooth([(78, 232, 1), (312, 230, 1), (316, 244), (300, 254, 1), (90, 254, 1), (76, 246)], True, 2), .5, 6))
    studs = []
    for x in (104, 138, 208, 248, 288):
        studs.append(R(blob([(x - 9, 252, 1), (x + 9, 252, 1), (x + 6, 272, 1), (x - 6, 272, 1)], .2, x)))
    collar = R(blob([(84, 108, 1), (148, 100, 1), (144, 118), (90, 124)], .3, 2))
    tongue = R(blob([(130, 90), (156, 82), (172, 92), (168, 132), (146, 126)], .4, 3))
    puffs = []
    PUFFS = ((70, 250, 17), (48, 230, 12), (40, 262, 10), (28, 246, 7))
    for i, (x, y, r) in enumerate(PUFFS):
        puffs.append(ell(x, y, r, r * .86, 0, .8, i))
    sparks = [(330, 120, 16), (300, 82, 10), (346, 300, 10)]
    sp_polys = [star(x, y, r, 0, 4, .3) for x, y, r in sparks]
    outline(a, puffs + studs + [sole, boot, tongue] + sp_polys)
    # smoke puffs behind the heel
    for p, (x, y, r) in zip(puffs, PUFFS):
        a.fill(p, "#b9b2c8")
        a.fill(clip(p, ell(x - r * .25, y - r * .25, r * .8, r * .7)), "#e4e0ee")
        a.fill(ell(x - r * .35, y - r * .35, r * .25, r * .2), "#ffffff")
        a.ink(p, MID_W * .7, heavy=False)
    # studs
    for s in studs:
        a.fill(s, TIN[1])
        a.fill(clip(s, R(half(0, 260, 0, True))), TIN[0])
        a.ink(s, MID_W * .7, heavy=False)
    # sole plate: dark, with a light line along its top
    a.fill(sole, "#3a3346")
    a.fill(clip(sole, R(half(0, 244, 0, True))), "#5c5470")
    a.ink(sole, MID_W, heavy=False)
    # the tongue
    a.fill(tongue, GOLD[1])
    a.fill(clip(tongue, R(half(150, 0, 80, False))), GOLD[0])
    a.ink(tongue, MID_W * .8, heavy=False)
    # the boot: polished gold, a long light band along the top, dark under the toe
    a.fill(boot, GOLD[1])
    a.fill(clip(boot, R(ell(170, 176, 150, 64))), GOLD[0])
    band(a, R([(90, 140), (140, 150), (200, 168), (262, 186), (298, 200)]), 10, GOLD[2])
    band(a, R([(120, 226), (200, 230), (290, 228)]), 9, GOLD[3])
    a.fill(R(ell(300, 204, 8, 5, 20)), "#ffffff")
    # heel counter seam and the toe cap seam
    line(a, R([(108, 120), (112, 170), (104, 232)]), MID_W * .8, INK, ends=(.3, .3))
    line(a, R([(262, 170), (250, 200), (254, 236)]), MID_W * .8, INK, ends=(.3, .3))
    # three dark stripes on the side
    for k in range(3):
        x = 152 + k * 22
        line(a, R([(x, 228), (x + 22, 184), (x + 30, 168)]), 7, GOLD[3], ends=(.5, .9), amp=.1)
    # laces across the top
    for k in range(5):
        x = 168 + k * 18
        y = 128 + k * 8.5
        p, q = R([(x - 8, y - 6), (x + 10, y + 10)])
        line(a, [p, q], 7, INK, ends=(.7, .7))
        line(a, [p, q], 3.6, "#fff7e2", ends=(.7, .7))
    for k in range(6):
        x, y = 162 + k * 18, 132 + k * 8.5
        p = R([(x, y + 10)])[0]
        a.fill(ell(p[0], p[1], 3), INK)
    a.ink(collar, MID_W * .8, heavy=False)
    a.fill(collar, "#2e2a3c")
    a.ink(boot, MID_W, heavy=False)
    glint(a, *R([(232, 168)])[0], 13)
    # sparks
    for (x, y, r), p in zip(sparks, sp_polys):
        a.fill(p, GOLD[0])
        a.fill(clip(p, half(x, y, 45, False)), GOLD[1])
        a.fill(star(x - r * .1, y - r * .1, r * .4, 0, 4, .4), "#fffbe8")
    # speed lines from the toe
    for x, y, l in ((20, 170, 44), (30, 200, 30)):
        line(a, [(x, y), (x + l, y - 6)], 7, INK, ends=(.4, .9))
    return a


# ---------- the relics you unlock with a style ----------
RED = ("#e2463b", "#a92b25", "#ff9b8a", "#741a16")
IRON = ("#8d97ad", "#5d6680", "#ccd5e6", "#3c435a")
CLOTH = ("#fff7e2", "#d8ccb0", "#ffffff", "#a99c80")


def puff(a, x, y, r):
    a.ink(ell(x, y, r, r * .9), OUT_W * .6, heavy=False)
    a.fill(ell(x, y, r, r * .9), "#f4f1ea")
    a.fill(ell(x - r * .2, y - r * .25, r * .5, r * .4), "#ffffff")


def battering_ram():
    a = new()
    R = lambda pts: move(pts, rot=-14, about=(180, 180))
    log = R(wobble(smooth([(34, 138, 1), (232, 128, 1), (236, 238, 1), (34, 232, 1)], True, 3), 1.2, 4))
    head = R(smooth([(224, 116, 1), (268, 116), (330, 142), (344, 184), (330, 228), (268, 252), (224, 252, 1)]))
    end = R(ell(36, 185, 21, 48))
    horn = [R(smooth([(262, y0), (276, y1), (316, y2), (330, y3), (300, y4), (262, y5)])) for y0, y1, y2, y3, y4, y5 in
            ((128, 84, 62, 84, 98, 132), (240, 284, 306, 284, 270, 236))]
    outline(a, [log, end, head] + horn)
    a.fill(log, WOOD[1])
    a.fill(clip(log, R(half(0, 198, 0, True))), WOOD[0])
    a.fill(clip(log, R(half(0, 156, 0, True))), WOOD[2])
    for y, x0, x1 in ((166, 70, 128), (186, 108, 206), (212, 66, 140), (172, 156, 214)):
        line(a, R([(x0, y), ((x0 + x1) / 2, y + 3), (x1, y - 1)]), THIN_W * 1.3, WOOD[3])
    a.ink(log, MID_W, heavy=False)
    for x in (84, 182):
        hoop = R([(x - 11, 130), (x + 11, 129), (x + 11, 240), (x - 11, 239)])
        a.fill(hoop, IRON[1])
        a.fill(clip(hoop, R(half(0, 190, 0, True))), IRON[0])
        a.ink(hoop, MID_W * .8, heavy=False)
        for y in (148, 184, 220):
            a.fill(R(ell(x, y, 4)), IRON[2])
    a.fill(end, WOOD[2])
    for k in (.72, .42):
        a.ink(R(ell(36, 185, 21 * k, 48 * k)), THIN_W, color=WOOD[3], heavy=False)
    a.ink(end, MID_W * .8, heavy=False)
    for h in horn:
        a.fill(h, GOLD[1])
        a.fill(clip(h, R(half(286, 185, 90, False))), GOLD[0])
        a.ink(h, MID_W, heavy=False)
    a.fill(head, IRON[1])
    a.fill(clip(head, R(half(0, 206, -8, True))), IRON[0])
    a.fill(clip(head, R(half(0, 146, -8, True))), IRON[2])
    a.ink(head, MID_W, heavy=False)
    # an angry face on the iron
    for y in (164, 210):
        a.fill(R(ell(290, y, 11, 9)), "#fff4c8")
        a.fill(R(ell(294, y, 5)), INK)
    line(a, R([(278, 144), (302, 158)]), 9)
    line(a, R([(278, 232), (302, 218)]), 9)
    for y in (180, 194):
        a.fill(R(ell(330, y, 5, 4)), INK)
    glint(a, *R([(252, 140)])[0], 12)
    return a


def air_horn():
    a = new()
    R = lambda pts: move(pts, rot=-10, about=(180, 180))
    can = R(smooth([(92, 174, 1), (178, 174, 1), (182, 322), (135, 334), (88, 322)]))
    cap = R(smooth([(98, 138, 1), (172, 138, 1), (180, 176, 1), (90, 176, 1)]))
    bell = R(smooth([(120, 98, 1), (196, 92), (268, 42, 1), (274, 172, 1), (196, 126), (120, 128, 1)]))
    mouth_ = R(ell(271, 107, 23, 66))
    neck_ = R([(118, 112), (152, 112), (152, 142), (118, 142)])
    waves = [R(arc(280, 107, r, r * 1.05, -34, 34, 16)) for r in (50, 78)]
    outline(a, [can, cap, neck_, bell, mouth_])
    for w in waves:
        a.brush(w, 24, INK, ends=(.6, .6), amp=.1)
        a.brush(w, 11, GOLD[0], ends=(.6, .6), amp=.1)
    a.fill(can, SKY[1])
    a.fill(clip(can, R(half(152, 0, 90, False))), SKY[0])
    a.fill(clip(can, R([(98, 100), (110, 100), (110, 360), (98, 360)])), SKY[2])
    label = clip(can, R([(60, 214), (220, 214), (220, 286), (60, 286)]))
    a.fill(label, "#fff7e2")
    a.fill(clip(label, R(half(160, 0, 90, True))), "#d8ccb0")
    zap = R([(136, 218), (158, 218), (144, 244), (160, 244), (124, 284), (132, 254), (114, 254)])
    a.fill(zap, RED[0])
    a.ink(zap, THIN_W * 1.3, heavy=False)
    a.ink(can, MID_W, heavy=False)
    lit(a, cap, TIN, R(half(150, 0, 90, False)))
    lit(a, neck_, TIN, R(half(140, 0, 90, False)), MID_W * .8)
    a.fill(bell, RED[1])
    a.fill(clip(bell, R(half(0, 116, 0, True))), RED[0])
    band(a, R([(134, 105), (196, 100), (250, 68)]), 7, RED[2])
    a.ink(bell, MID_W, heavy=False)
    a.fill(mouth_, RED[2])
    a.fill(R(ell(274, 107, 15, 52)), "#3a0f16")
    a.fill(R(ell(278, 116, 9, 32)), RED[3])
    a.ink(mouth_, MID_W, heavy=False)
    return a


def boxing_glove():
    a = new()
    R = lambda pts: move(pts, rot=16, about=(180, 180))
    fist = R(smooth([(112, 226), (76, 178), (74, 108), (124, 54), (204, 46), (268, 84), (284, 150), (256, 212), (232, 238), (170, 246)]))
    thumb = R(smooth([(96, 208), (62, 168), (70, 124), (104, 116), (138, 142), (164, 168), (160, 202), (128, 220)]))
    cuff = R(smooth([(112, 232, 1), (240, 228, 1), (252, 318, 1), (180, 328), (104, 320, 1)]))
    outline(a, [fist, thumb, cuff])
    a.fill(fist, RED[1])
    a.fill(clip(fist, R(ell(162, 126, 112, 98))), RED[0])
    band(a, R([(122, 80), (168, 62), (218, 70)]), 15, RED[2])
    a.fill(R(ell(246, 104, 9, 6, 40)), "#ffffff")
    line(a, R([(206, 128), (232, 160), (228, 204)]), MID_W * .8, RED[3])
    a.ink(fist, MID_W, heavy=False)
    a.fill(thumb, RED[1])
    a.fill(clip(thumb, R(ell(100, 156, 46, 46))), RED[0])
    band(a, R([(80, 142), (96, 130), (112, 136)]), 9, RED[2])
    a.ink(thumb, MID_W, heavy=False)
    lit(a, cuff, CLOTH, R(half(206, 0, 90, False)))
    a.fill(clip(cuff, R([(80, 288), (280, 284), (280, 306), (80, 310)])), SKY[0])
    for k in range(3):
        x = 154 + k * 24
        line(a, R([(x - 9, 246), (x + 9, 268)]), 6)
        line(a, R([(x + 9, 246), (x - 9, 268)]), 6)
    a.ink(cuff, MID_W, heavy=False)
    for x, y, r, rot in ((44, 60, 24, 10), (320, 52, 18, 30), (324, 236, 14, 0)):
        p = star(x, y, r, rot, 4, .4)
        a.ink(p, OUT_W * .7, heavy=False)
        a.fill(p, GOLD[0])
        a.fill(star(x, y, r * .5, rot, 4, .4), "#fffbe8")
    return a


def race_flag():
    a = new()
    pole = [(58, 34), (72, 30), (128, 336), (112, 340)]

    def P(u, v):  # u along the cloth, v down it
        return (72 + 232 * u + 20 * v, 44 + 22 * math.sin(u * 6.1 + .5) + 10 * u + 152 * v)
    N = 40
    cloth = [P(i / N, 0) for i in range(N + 1)] + [P(1, i / 10) for i in range(11)] + [P(1 - i / N, 1) for i in range(N + 1)]
    knob = ell(64, 28, 14)
    outline(a, [pole, cloth, knob])
    lit(a, pole, WOOD, half(82, 0, 80, False), MID_W * .8)
    a.fill(cloth, "#fffbef")
    for c in range(6):
        for r in range(4):
            u0, u1, v0, v1 = c / 6, (c + 1) / 6, r / 4, (r + 1) / 4
            cell = [P(u0 + (u1 - u0) * i / 8, v0) for i in range(9)] + [P(u1 - (u1 - u0) * i / 8, v1) for i in range(9)]
            deep = math.cos((u0 + .08) * 6.1 + .5) > .2
            if (c + r) % 2:
                a.fill(cell, "#1f1c2e" if deep else "#3a3654")
            elif deep:
                a.fill(cell, "#d3cde0")
    a.ink(cloth, MID_W, heavy=False)
    lit(a, knob, GOLD, half(68, 0, 60, False), MID_W * .8)
    for x, y, l in ((168, 262, 92), (190, 294, 118), (178, 326, 70)):
        line(a, [(x, y), (x + l, y - 6)], 17, INK, ends=(.3, .9))
        line(a, [(x + 4, y), (x + l - 8, y - 5)], 7, SKY[2], ends=(.3, .9))
    return a


def springy_laces():
    a = new()
    R = lambda pts: move(pts, rot=-12, about=(180, 150))
    boot_ = R(smooth([(82, 62, 1), (150, 54, 1), (168, 106), (226, 134), (296, 152), (316, 186), (306, 206, 1), (80, 206, 1), (72, 130)]))
    sole = R(smooth([(70, 202, 1), (312, 202, 1), (308, 224), (190, 228), (74, 224)]))
    cuff = R(ell(116, 60, 35, 11, -6))
    coils = []
    for cx_ in (112, 254):
        pts = []
        for i in range(97):
            t = i / 96
            pts.append((cx_ + 27 * math.sin(t * TAU * 3.0 + .4), 234 + t * 84 + 7 * math.cos(t * TAU * 3.0 + .4)))
        coils.append(R(pts))
    feet = [R(ell(cx_, 324, 38, 9)) for cx_ in (112, 254)]
    outline(a, feet)
    for c in coils:
        a.brush(c, 27, INK, ends=(.9, .9), amp=.1)
    outline(a, [boot_, sole, cuff])
    for f in feet:
        lit(a, f, IRON, move(f, dy=-6), MID_W * .7)
    for c in coils:
        a.brush(c, 14, IRON[1], ends=(.9, .9), amp=.1)
        a.brush(move(c, dx=-1.5, dy=-2.5), 6, IRON[2], ends=(.9, .9), amp=.1)
    a.fill(boot_, "#2e9a58")
    a.fill(clip(boot_, R(ell(172, 122, 140, 66))), "#43c274")
    band(a, R([(98, 88), (96, 132), (106, 166)]), 11, "#9af0b6")
    toe = clip(boot_, R(half(262, 0, 78, True)))
    a.fill(toe, "#fff7e2")
    line(a, R([(262, 148), (252, 178), (258, 206)]), MID_W * .8)
    a.ink(boot_, MID_W, heavy=False)
    a.fill(cuff, "#174a30")
    a.ink(cuff, MID_W * .8, heavy=False)
    lit(a, sole, CLOTH, R(half(0, 214, 0, True)))
    for k in range(4):
        x, y = 158 + k * 21, 90 + k * 14
        p, q = R([(x - 16, y + 18), (x + 12, y)])
        line(a, [p, q], 13, INK, ends=(.8, .8))
        line(a, [p, q], 7, "#ffd84a", ends=(.8, .8))
    for loop in ([(160, 74), (186, 40), (214, 38), (212, 62), (164, 78)], [(158, 72), (166, 26), (190, 10), (196, 30), (162, 76)]):
        pts = R(smooth(loop, False, 2))
        a.brush(pts, 17, INK, ends=(.8, .8), amp=.1)
        a.brush(pts, 8, "#ffd84a", ends=(.8, .8), amp=.1)
    return a


def disco_ball():
    a = new()
    cx, cy, r = 180, 206, 122
    ball = ell(cx, cy, r)
    hook = ell(cx, 74, 17, 17)
    cap = [(cx - 28, 78), (cx + 28, 78), (cx + 36, 98), (cx - 36, 98)]
    a.brush([(cx, 8), (cx, 62)], 20, INK, ends=(.9, .9), amp=.1)
    outline(a, [ball, cap, hook])
    a.brush([(cx, 8), (cx, 62)], 7, IRON[2], ends=(.9, .9), amp=.1)
    a.fill(ball, "#4a3f7a")
    tones = ("#e9e4ff", "#b7a8f0", "#8a78d6", "#5f4fae", "#ff8ad0", "#7fe6ff", "#ffe07a")
    rows = 9
    for j in range(rows):
        f0, f1 = -math.pi / 2 + math.pi * j / rows, -math.pi / 2 + math.pi * (j + 1) / rows
        n = 12
        for i in range(n):
            g0, g1 = -math.pi / 2 + math.pi * i / n, -math.pi / 2 + math.pi * (i + 1) / n
            m = .07
            q = [(cx + r * math.cos(f) * math.sin(g), cy + r * math.sin(f)) for f, g in
                 ((f0 + m * .5, g0 + m * .5), (f0 + m * .5, g1 - m * .5), (f1 - m * .5, g1 - m * .5), (f1 - m * .5, g0 + m * .5))]
            f, g = (f0 + f1) / 2, (g0 + g1) / 2
            light = -.55 * math.cos(f) * math.sin(g) - .6 * math.sin(f) + .55 * math.cos(f) * math.cos(g)
            h = (i * 7 + j * 13 + i * j * 3) % 17
            c = tones[4 + h % 3] if h < 5 and light > .05 else tones[0 if light > .78 else (1 if light > .42 else (2 if light > .02 else 3))]
            a.fill(q, c)
    a.ink(ball, MID_W, heavy=False)
    lit(a, cap, TIN, half(cx + 8, 0, 90, False), MID_W * .8)
    a.ink(hook, MID_W * 1.3, color=INK, heavy=False)
    a.fill(hook, TIN[0])
    a.fill(ell(cx, 74, 7), INK)
    for x, y, q, c in ((124, 150, 30, "#ffffff"), (322, 92, 24, "#ff8ad0"), (38, 108, 20, "#7fe6ff"), (330, 314, 17, "#ffe07a")):
        p = star(x, y, q, 0, 4, .28)
        if x != 124:
            a.ink(p, OUT_W * .7, heavy=False)
        a.fill(p, c)
    return a


def paper_pads():
    a = new()
    for dx, rot, seed in ((-62, -11, 3), (66, 9, 7)):
        cx = 180 + dx
        R = lambda pts: move(pts, rot=rot, about=(cx, 180))
        pad = R(wobble(smooth([(cx - 56, 56, 1), (cx - 12, 44), (cx + 56, 54, 1), (cx + 48, 190), (cx + 40, 306, 1), (cx, 318), (cx - 42, 308, 1), (cx - 50, 190)]), 2.2, seed))
        outline(a, [pad])
        a.fill(pad, "#cfc6ae")
        a.fill(clip(pad, R(half(cx + 24, 0, 90, False))), "#f3ecd8")
        a.fill(clip(pad, R([(cx - 44, 0), (cx - 32, 0), (cx - 30, 400), (cx - 42, 400)])), "#fffaf0")
        # headline, picture and columns of print
        for y, w in ((78, 74), (94, 56)):
            line(a, R([(cx - 36, y), (cx - 36 + w, y - 1)]), 10, "#3a3654", ends=(.9, .9))
        pic = R([(cx - 36, 152), (cx + 2, 151), (cx + 2, 192), (cx - 36, 193)])
        a.fill(pic, "#8d88a4")
        a.fill(R(ell(cx - 17, 172, 12)), "#fffaf0")
        a.fill(R(star(cx - 17, 172, 8, 0, 5, .55)), "#3a3654")
        for k in range(4):
            line(a, R([(cx + 10, 156 + k * 11), (cx + 36, 156 + k * 11)]), 4, "#8d88a4", ends=(.8, .8))
        for k in range(5):
            line(a, R([(cx - 34, 206 + k * 10), (cx + 34 - (k == 4) * 24, 206 + k * 10)]), 4, "#8d88a4", ends=(.8, .8))
        a.ink(pad, MID_W, heavy=False)
        for y in (122, 276):  # tape round the shin
            tape = clip(R([(cx - 80, y - 12), (cx + 80, y - 15), (cx + 80, y + 9), (cx - 80, y + 12)]), pad) if False else R([(cx - 57 + (y > 200) * 9, y - 11), (cx + 57 - (y > 200) * 10, y - 13), (cx + 56 - (y > 200) * 10, y + 10), (cx - 56 + (y > 200) * 9, y + 12)])
            a.fill(tape, RED[1])
            a.fill(clip(tape, R(half(cx + 24, 0, 90, False))), RED[0])
            line(a, R([(cx - 44, y - 4), (cx + 14, y - 5)]), 4, RED[2])
            a.ink(tape, MID_W * .8, heavy=False)
    return a


def lucky_socks():
    a = new()
    base = [(66, 40, 1), (150, 34, 1), (156, 128), (170, 196), (226, 236), (240, 274), (212, 300), (150, 294), (92, 254), (70, 190)]
    for back, dx, dy, rot in ((True, 74, -14, 12), (False, -14, 22, -4)):
        R = lambda pts: move([(x + dx, y + dy) for x, y in pts], rot=rot, about=(170, 180))
        sock = R(smooth(base))
        outline(a, [sock])
        a.fill(sock, "#2c7a45" if back else "#2f9a55")
        a.fill(clip(sock, R(ell(108, 150, 62, 190))), "#37a05c" if back else "#46c078")
        for y in (92, 132, 172):
            a.fill(clip(sock, R([(40, y), (200, y - 6), (200, y + 12), (40, y + 18)])), "#fff7e2" if not back else "#d8ccb0")
        for part in (R(ell(232, 276, 36, 40)), R(ell(74, 236, 32, 34))):
            a.fill(clip(sock, part), GOLD[0] if not back else GOLD[1])
        a.ink(sock, MID_W, heavy=False)
        top = R(smooth([(58, 32, 1), (156, 26, 1), (158, 62, 1), (62, 70, 1)]))
        a.ink(top, OUT_W, heavy=False)
        lit(a, top, CLOTH, R(half(122, 0, 90, False)))
        for k in range(5):
            line(a, R([(74 + k * 18, 38), (75 + k * 18, 60)]), THIN_W * 1.3, CLOTH[3])
        if not back:
            patch = R([(104, 214), (142, 206), (150, 242), (112, 250)])
            a.fill(patch, RED[0])
            a.ink(patch, MID_W * .7, heavy=False)
            for x, y in ((102, 224), (106, 242), (146, 214), (150, 232)):
                line(a, R([(x - 6, y), (x + 6, y - 2)]), THIN_W * 1.6, "#fff7e2")
            fl = [R(ell(92 + 11 * math.cos(math.radians(t)), 156 + 11 * math.sin(math.radians(t)), 9)) for t in (45, 135, 225, 315)]
            for f in fl:
                a.ink(f, MID_W, heavy=False)
            for f in fl:
                a.fill(f, "#c8f58a")
    for x, y in ((40, 330), (312, 322), (300, 40)):  # the smell
        w = [(x + 7 * math.sin(k * .9), y - k * 7) for k in range(9)]
        a.brush(w, 15, INK, ends=(.5, .5), amp=.1)
        a.brush(w, 6, "#c8f58a", ends=(.5, .5), amp=.1)
    return a


# --- Inspired by what sports roguelikes do with their artefacts: relics for a situation ------
def dented_post():
    a = new()
    R = lambda pts: move(pts, rot=6, about=(180, 180))
    left = R(smooth([(70, 58, 1), (112, 58, 1), (112, 130), (134, 176), (114, 222), (112, 330, 1), (70, 330, 1), (70, 226), (92, 178), (70, 128)]))
    bar = R([(62, 40), (330, 40), (330, 84), (62, 84)])
    net = [R([(112 + k * 40, 84), (118 + k * 32, 300)]) for k in range(1, 6)] + [R([(118, 124 + k * 44), (322 - k * 12, 124 + k * 42)]) for k in range(4)]
    for n in net:
        a.brush(n, 13, INK, ends=(.8, .5), amp=.3)
    for n in net:
        a.brush(n, 5.5, "#d8e6f5", ends=(.8, .5), amp=.3)
    outline(a, [left, bar])
    lit(a, left, CLOTH, R(half(100, 0, 90, False)))
    lit(a, bar, CLOTH, R(half(0, 68, 0, True)))
    for y in (92, 258):
        a.fill(clip(left, R([(40, y), (150, y), (150, y + 30), (40, y + 30)])), RED[0])
    a.fill(clip(bar, R([(230, 0), (270, 0), (270, 100), (230, 100)])), RED[0])
    a.ink(left, MID_W, heavy=False)
    a.ink(bar, MID_W, heavy=False)
    for p in ([(88, 160), (100, 172), (92, 182)], [(120, 156), (110, 166)], [(122, 198), (108, 190)]):
        line(a, R(p), THIN_W * 1.4)
    b = R(star(214, 188, 74, 8, 11, .6))
    a.ink(b, OUT_W, heavy=False)
    a.fill(b, GOLD[0])
    a.fill(R(star(214, 188, 48, 8, 11, .62)), "#fff3c4")
    ball = R(ell(216, 188, 34))
    a.ink(ball, MID_W * 1.2, heavy=False)
    lit(a, ball, CLOTH, R(ell(208, 180, 30)))
    a.fill(R(star(216, 188, 15, 0, 5, .8)), INK)
    for t in range(5):
        q = math.radians(t * 72 - 90)
        a.fill(clip(ball, R(ell(216 + 33 * math.cos(q), 188 + 33 * math.sin(q), 9))), INK)
    return a


def underdog_collar():
    a = new()
    strap = smooth([(40, 112), (62, 66), (180, 44), (298, 66), (320, 112), (300, 170), (180, 206), (60, 170)])
    hole = smooth([(76, 110), (96, 88), (180, 76), (264, 88), (284, 110), (262, 134), (180, 152), (98, 134)])
    tag_ = smooth([(110, 226), (134, 208), (152, 226), (208, 226), (226, 208), (250, 226), (246, 250), (228, 260), (228, 284), (246, 296), (250, 318), (226, 336), (208, 318), (152, 318), (134, 336), (110, 318), (114, 296), (132, 284), (132, 260), (114, 250)])
    ring_ = ell(180, 206, 20)
    spikes = [move([(x - 13, y), (x + 13, y), (x, y - 34)], rot=r, about=(x, y)) for x, y, r in ((52, 92, -58), (92, 62, -26), (150, 50, -8), (210, 50, 8), (268, 62, 26), (308, 92, 58))]
    outline(a, spikes + [strap, ring_, tag_])
    for s in spikes:
        lit(a, s, IRON, half(s[2][0] + 3, 0, 90, False), MID_W * .7)
    a.fill(strap, RED[1])
    a.fill(clip(strap, half(0, 176, 0, True)), RED[0])
    a.fill(hole, "#5a1420")
    a.fill(clip(hole, half(0, 112, 0, False)), "#7d2030")
    a.ink(hole, MID_W, heavy=False)
    a.ink(strap, MID_W, heavy=False)
    for x, y in ((74, 146), (112, 166), (248, 166), (286, 146)):
        a.fill(ell(x, y, 8), INK)
        a.fill(ell(x - 1, y - 1, 5), GOLD[2])
    buckle = [(150, 154), (210, 154), (210, 200), (150, 200)]
    lit(a, buckle, GOLD, half(190, 0, 80, False))
    a.fill([(162, 166), (198, 166), (198, 189), (162, 189)], RED[1])
    line(a, [(158, 178), (204, 178)], 9, GOLD[3])
    a.ink(ring_, 15, heavy=False)
    a.ink(ring_, 6, color=TIN[2], heavy=False)
    lit(a, tag_, GOLD, half(0, 288, -6, True))
    up = [(180, 232), (206, 264), (190, 264), (190, 306), (170, 306), (170, 264), (154, 264)]
    a.fill(up, "#fff7d8")
    a.ink(up, MID_W * .8, heavy=False)
    return a


def first_aid():
    a = new()
    R = lambda pts: move(pts, rot=-7, about=(180, 200))
    lid = R(smooth([(46, 150, 1), (62, 84), (180, 74), (298, 84), (314, 150, 1)]))
    box = R(smooth([(46, 150, 1), (314, 150, 1), (306, 316, 1), (54, 316, 1)]))
    grip = R(arc(180, 84, 52, 44, 180, 360))
    a.brush(grip, 38, INK, ends=(1, 1), amp=.1)
    a.brush(grip, 19, TIN[1], ends=(1, 1), amp=.1)
    outline(a, [box, lid])
    lit(a, box, RED, R(half(262, 0, 86, False)))
    lit(a, lid, RED, R(half(262, 0, 86, False)))
    band(a, R([(74, 128), (92, 100), (150, 92)]), 11, RED[2])
    for x, y in ((74, 292), (288, 292), (64, 172), (300, 172)):
        a.fill(R(ell(x, y, 5)), RED[3])
    disc = R(ell(180, 226, 68))
    lit(a, disc, CLOTH, R(ell(172, 218, 64)))
    plus = R([(160, 178), (200, 178), (200, 206), (228, 206), (228, 246), (200, 246), (200, 274), (160, 274), (160, 246), (132, 246), (132, 206), (160, 206)])
    a.fill(plus, "#36a862")
    a.fill(clip(plus, R(half(190, 0, 80, True))), "#227a45")
    a.ink(plus, MID_W * .8, heavy=False)
    latch = R([(164, 136), (196, 136), (196, 168), (164, 168)])
    lit(a, latch, GOLD, R(half(184, 0, 80, False)), MID_W * .9)
    # a plaster over a dent
    pl = move(smooth([(236, 104), (302, 104), (312, 118), (302, 132), (236, 132), (226, 118)]), rot=38, about=(268, 118))
    outline(a, [pl], OUT_W * .7)
    lit(a, pl, ("#f3c69a", "#d79f6e", "#ffe0bd", "#a8713f"), half(268, 118, 38, True), MID_W * .7)
    for dx in (-6, 6):
        for dy in (-5, 5):
            a.fill(ell(268 + dx, 118 + dy, 2.6), "#a8713f")
    return a


def chewed_die():
    a = new()
    top = [(180, 40), (308, 96), (182, 158), (52, 100)]
    front_ = [(52, 100), (182, 158), (184, 322), (66, 254)]
    hull = [(180, 40), (308, 96), (304, 176), (288, 196), (262, 206), (254, 232), (232, 240), (226, 270), (206, 280), (202, 311), (184, 322), (66, 254), (52, 100)]
    hull = wobble(smooth([(x, y, 1) for x, y in hull]), 1.0, 5)
    outline(a, [hull])
    pal = ("#fff3da", "#e6cf9f", "#ffffff", "#b89a62")
    a.fill(hull, pal[1])
    a.fill(clip(hull, top), pal[2])
    a.fill(clip(hull, front_), pal[0])
    a.fill(clip(hull, [(300, 180), (262, 206), (254, 232), (232, 240), (226, 270), (206, 280), (202, 314), (188, 318), (190, 276), (212, 262), (216, 232), (240, 222), (248, 196)]), pal[3])
    for e in ([(52, 100), (182, 158), (308, 96)], [(182, 158), (184, 322)]):
        line(a, e, MID_W * .9)
    for x, y in ((180, 98),):
        a.fill(ell(x, y, 20, 10), RED[0])
        a.ink(ell(x, y, 20, 10), THIN_W, heavy=False)
    for x, y in ((86, 152), (150, 180), (118, 206), (90, 226), (152, 264)):
        a.fill(ell(x, y, 11, 14, -14), INK)
    for x, y in ((214, 178), (272, 150), (218, 220)):
        a.fill(ell(x, y, 10, 14, 14), INK)
    a.ink(hull, MID_W, heavy=False)
    for x, y, r in ((288, 280, 13), (252, 312, 10), (322, 246, 8), (300, 320, 7)):
        c = wobble(ell(x, y, r), 2, int(x))
        a.ink(c, OUT_W * .6, heavy=False)
        a.fill(c, pal[0])
    for w in (arc(60, 60, 40, 40, 170, 270), arc(60, 60, 18, 18, 170, 270)):
        a.brush(w, 16, INK, ends=(.5, .5), amp=.1)
        a.brush(w, 7, GOLD[0], ends=(.5, .5), amp=.1)
    return a


def snooze_button():
    a = new()
    body_ = smooth([(48, 210), (60, 140), (120, 106), (240, 106), (300, 140), (312, 210), (300, 290), (240, 312), (120, 312), (60, 290)])
    feet = [ell(96, 316, 26, 18, 20), ell(264, 316, 26, 18, -20)]
    btn = smooth([(104, 112, 1), (112, 60), (180, 46), (248, 60), (256, 112, 1)])
    outline(a, feet + [btn, body_])
    for f in feet:
        lit(a, f, IRON, half(0, 316, 0, True))
    a.fill(btn, RED[1])
    a.fill(clip(btn, ell(166, 92, 82, 52)), RED[0])
    band(a, [(130, 82), (152, 68), (190, 64)], 10, RED[2])
    a.ink(btn, MID_W, heavy=False)
    a.fill(body_, PURPLE[1])
    a.fill(clip(body_, ell(162, 190, 136, 100)), PURPLE[0])
    band(a, [(78, 168), (100, 136), (146, 124)], 10, PURPLE[2])
    a.ink(body_, MID_W, heavy=False)
    scr = smooth([(82, 164, 1), (278, 164, 1), (284, 270, 1), (76, 270, 1)])
    a.fill(scr, "#1c1433")
    a.ink(scr, MID_W, heavy=False)
    # asleep on the screen
    for x in (130, 230):
        line(a, arc(x, 200, 24, 14, 10, 170), 9, "#8ef0c0", ends=(.6, .6))
    m_ = ell(180, 244, 13, 10)
    a.fill(m_, "#8ef0c0")
    for x, y, k in ((282, 88, 1.0), (318, 46, .72)):
        z = [(x - 18 * k, y - 18 * k), (x + 18 * k, y - 18 * k), (x - 18 * k, y + 18 * k), (x + 18 * k, y + 18 * k)]
        a.brush(z, 25 * k, INK, ends=(.9, .9), amp=.1)
        a.brush(z, 11 * k, "#fff7e2", ends=(.9, .9), amp=.1)
    return a


def soggy_pretzel():
    a = new()
    rope = smooth([(100, 282), (150, 214), (206, 160), (262, 128), (300, 84), (246, 56), (190, 74), (180, 96), (170, 74), (114, 56), (60, 84), (98, 128), (154, 160), (210, 214), (260, 282)], False, 3)
    belly = smooth([(300, 84), (330, 150), (300, 232), (240, 278), (180, 290), (120, 278), (60, 232), (30, 150), (60, 84)], False, 3)
    for r in (belly, rope):
        a.brush(r, 66, INK, ends=(.95, .95), amp=.6)
    for r in (belly, rope):
        a.brush(r, 44, "#a85a22", ends=(.95, .95), amp=.6)
        a.brush(move(r, dx=-3, dy=-5), 27, "#d98a3c", ends=(.95, .95), amp=.6)
        a.brush(move(r, dx=-6, dy=-10), 8, "#ffc777", ends=(.8, .8), amp=.6)
    for i, (x, y) in enumerate(((52, 176), (84, 246), (150, 284), (226, 278), (304, 200), (318, 130), (112, 62), (240, 62), (180, 186), (126, 150), (240, 142), (68, 92))):
        s = move([(x - 7, y - 6), (x + 7, y - 6), (x + 7, y + 6), (x - 7, y + 6)], rot=i * 37, about=(x, y))
        a.ink(s, 5, heavy=False)
        a.fill(s, "#fffbef")
    for x, y, r in ((78, 318, 17), (182, 330, 21), (286, 304, 16), (326, 262, 11)):
        d = smooth([(x, y - r * 1.8, 1), (x + r, y + r * .2), (x, y + r), (x - r, y + r * .2)])
        a.ink(d, OUT_W * .8, heavy=False)
        a.fill(d, GLASS[1])
        a.fill(clip(d, ell(x - r * .2, y, r * .7, r)), GLASS[0])
        a.fill(ell(x - r * .3, y, r * .2), "#ffffff")
    return a


def jukebox():
    a = new()
    body_ = smooth([(76, 330, 1), (70, 150), (108, 66), (180, 40), (252, 66), (290, 150), (284, 330, 1)])
    foot = smooth([(62, 316, 1), (298, 316, 1), (304, 346, 1), (56, 346, 1)])
    outline(a, [body_, foot])
    a.fill(body_, WOOD[1])
    a.fill(clip(body_, half(262, 0, 90, False)), WOOD[0])
    a.ink(body_, MID_W, heavy=False)
    arch = lambda k, base=310: smooth([(180 - 92 * k, base, 1), (180 - 96 * k, 156), (180 - 64 * k, 156 - 74 * k), (180, 156 - 96 * k), (180 + 64 * k, 156 - 74 * k), (180 + 96 * k, 156), (180 + 92 * k, base, 1)])
    for k, c in ((1.0, GOLD[0]), (.86, "#ff6fb0"), (.72, "#6fe0ff")):
        r = arch(k)
        a.fill(r, c)
        a.fill(clip(r, half(236, 0, 90, True)), {GOLD[0]: GOLD[1], "#ff6fb0": "#c94586", "#6fe0ff": "#3aa3d0"}[c])
        a.ink(r, MID_W * .7, heavy=False)
    win = smooth([(122, 196, 1), (122, 150), (146, 112), (180, 100), (214, 112), (238, 150), (238, 196, 1)])
    a.fill(win, "#231a3d")
    disc = clip(win, ell(180, 178, 50, 50))
    a.fill(disc, "#3a3654")
    for r in (40, 30):
        a.ink(clip(win, ell(180, 178, r)), THIN_W * .8, color="#5a5578", heavy=False)
    a.fill(clip(win, ell(180, 178, 18)), RED[0])
    a.fill(clip(win, ell(180, 178, 5)), INK)
    a.ink(win, MID_W, heavy=False)
    panel = [(118, 206), (242, 206), (242, 302), (118, 302)]
    lit(a, panel, TIN, half(214, 0, 90, False))
    for k in range(5):
        c = (RED[0], GOLD[0], "#46c078", SKY[0], "#ff6fb0")[k]
        b = [(128 + k * 22, 214), (144 + k * 22, 214), (144 + k * 22, 230), (128 + k * 22, 230)]
        a.fill(b, c)
        a.ink(b, THIN_W, heavy=False)
    for k in range(5):
        line(a, [(132, 246 + k * 11), (228, 246 + k * 11)], 5, TIN[3])
    lit(a, foot, WOOD, half(0, 330, 0, True))
    for x, y, k in ((42, 92, 1.0), (322, 80, .9)):
        n = ell(x - 9 * k, y + 22 * k, 13 * k, 10 * k, -18)
        st = [(x + 2 * k, y + 20 * k), (x + 2 * k, y - 24 * k), (x + 20 * k, y - 12 * k)]
        a.brush(st, 19 * k, INK, ends=(.9, .7), amp=.1)
        a.ink(n, 13, heavy=False)
        a.fill(n, "#6fe0ff")
        a.brush(st, 7 * k, "#6fe0ff", ends=(.9, .7), amp=.1)
    return a


def egg_timer():
    a = new()
    R = lambda pts: move(pts, rot=8, about=(180, 200))
    egg = R(smooth([(180, 44), (252, 100), (290, 204), (262, 296), (180, 330), (98, 296), (70, 204), (108, 100)]))
    outline(a, [egg])
    a.fill(egg, "#e9cfa4")
    a.fill(clip(egg, R(ell(164, 172, 104, 142))), "#fff0d2")
    band(a, R([(108, 150), (126, 108), (158, 78)]), 12, "#ffffff")
    a.ink(egg, MID_W, heavy=False)
    belt, upper = clip(egg, R(ell(180, 130, 170, 152))), clip(egg, R(ell(180, 100, 190, 130)))
    a.fill(belt, RED[1])
    a.fill(clip(belt, R(half(236, 0, 90, False))), RED[0])
    a.ink(belt, MID_W, heavy=False)
    a.fill(upper, "#e9cfa4")
    a.fill(clip(upper, R(ell(164, 172, 104, 142))), "#fff0d2")
    band(a, R([(108, 150), (126, 108), (158, 78)]), 12, "#ffffff")
    a.ink(upper, MID_W, heavy=False)
    for k in range(11):
        u = -1 + 2 * k / 10
        x, y = 180 + 100 * math.sin(u * 1.35), 200 + 36 * math.cos(u * 1.2)
        line(a, R([(x, y), (x, y + (24 if k % 5 == 0 else 13))]), 6 if k % 5 == 0 else 4.5, "#fff7e2")
    ptr = R([(164, 206), (196, 206), (180, 236)])
    a.ink(ptr, MID_W * 1.2, heavy=False)
    a.fill(ptr, INK)
    # wide awake: it is about to ring
    for s in (-1, 1):
        e = R(ell(180 + s * 32, 142, 25, 29))
        a.fill(e, "#ffffff")
        a.ink(e, MID_W * .9, heavy=False)
        a.fill(R(ell(180 + s * 28, 146, 7)), INK)
    for x0, y0, x1, y1 in ((36, 130, 12, 114), (32, 178, 4, 178), (44, 84, 24, 60), (324, 130, 348, 114), (330, 178, 356, 178), (316, 84, 336, 60)):
        a.brush([(x0, y0), (x1, y1)], 19, INK, ends=(.7, .7), amp=.1)
        a.brush([(x0, y0), (x1, y1)], 8, GOLD[0], ends=(.7, .7), amp=.1)
    return a


def big_clock():
    a = new()
    face = ell(180, 176, 116)
    bells = [move(smooth([(-46, 0, 1), (-38, -32), (0, -46), (38, -32), (46, 0, 1)]), dx=x, dy=y, rot=r, about=(0, 0)) for x, y, r in ((98, 78, -38), (262, 78, 38))]
    legs = [smooth([(116, 264), (142, 280), (112, 336), (76, 344), (96, 306)]), smooth([(244, 264), (218, 280), (236, 326), (276, 350), (268, 306)])]
    outline(a, bells + legs + [face])
    a.brush([(180, 62), (180, 28)], 26, INK, ends=(.9, .9), amp=.1)
    a.brush([(180, 62), (180, 30)], 11, IRON[1], ends=(.9, .9), amp=.1)
    for b in bells:
        lit(a, b, GOLD, half(b[0][0] + 40, 0, 90, False))
    for l in legs:
        lit(a, l, WOOD, half(0, 300, 20, True))
    a.fill(face, RED[1])
    a.fill(clip(face, ell(168, 162, 108)), RED[0])
    a.ink(face, MID_W, heavy=False)
    inner = ell(180, 176, 88)
    lit(a, inner, CLOTH, ell(172, 168, 84))
    for k in range(12):
        q = math.radians(k * 30)
        r0 = 66 if k % 3 == 0 else 73
        line(a, [(180 + r0 * math.cos(q), 176 + r0 * math.sin(q)), (180 + 80 * math.cos(q), 176 + 80 * math.sin(q))], 8 if k % 3 == 0 else 5)
    # grumpy: brows for hands
    for s in (-1, 1):
        a.fill(ell(180 + s * 30, 168, 17, 19), "#ffffff")
        a.ink(ell(180 + s * 30, 168, 17, 19), MID_W * .8, heavy=False)
        a.fill(ell(180 + s * 26, 172, 6), INK)
    line(a, [(180, 160), (128, 134)], 13)
    line(a, [(180, 160), (240, 126)], 13)
    a.fill(ell(180, 160, 9), GOLD[0])
    line(a, arc(180, 226, 26, 14, 200, 340), 8)
    for x, l in ((8, 0), (0, 26), (12, 52)):
        a.brush([(x + 12, 160 + l), (x + 46, 160 + l)], 15, INK, ends=(.3, .8), amp=.1)
        a.brush([(x + 16, 160 + l), (x + 42, 160 + l)], 6, SKY[2], ends=(.3, .8), amp=.1)
    return a


def boil_wash():
    a = new()
    body_ = smooth([(56, 60, 1), (304, 60, 1), (310, 334, 1), (50, 334, 1)])
    outline(a, [body_])
    lit(a, body_, CLOTH, half(266, 0, 90, False))
    top = [(56, 60), (304, 60), (305, 112), (55, 112)]
    a.fill(top, SKY[0])
    a.fill(clip(top, half(266, 0, 90, True)), SKY[1])
    line(a, [(56, 112), (305, 112)], MID_W * .8)
    lit(a, ell(268, 86, 17), GOLD, ell(264, 82, 14), MID_W * .8)
    line(a, [(268, 86), (278, 74)], 6)
    slot = [(76, 74), (150, 74), (150, 98), (76, 98)]
    a.fill(slot, "#fff7e2")
    a.ink(slot, THIN_W * 1.3, heavy=False)
    a.fill(ell(184, 86, 8), RED[0])
    a.ink(body_, MID_W, heavy=False)
    lit(a, ell(180, 222, 94), TIN, ell(172, 214, 90))
    glass = ell(180, 222, 72)
    a.fill(glass, "#e0552a")
    a.fill(clip(glass, smooth([(90, 206, 1), (130, 192), (180, 210), (230, 192), (270, 208, 1), (270, 310, 1), (90, 310, 1)])), "#ff9a4a")
    shirt = move([(146, 204), (166, 196), (180, 206), (194, 196), (214, 204), (228, 228), (210, 238), (206, 230), (206, 272), (154, 272), (154, 230), (150, 238), (132, 228)], rot=-14, about=(180, 232))
    a.ink(shirt, MID_W * 1.3, heavy=False)
    a.fill(shirt, SKY[0])
    a.fill(clip(shirt, half(196, 0, 80, True)), SKY[1])
    for s in (-1, 1):
        a.fill(ell(178 + s * 13, 232, 9, 10), "#ffffff")
        a.fill(ell(178 + s * 12, 234, 3.6), INK)
    line(a, arc(180, 258, 9, 6, 190, 350), 5)
    for x, y, r in ((132, 196, 9), (226, 184, 11), (236, 262, 8), (126, 256, 7), (178, 172, 7)):
        a.fill(ell(x, y, r), "#ffe0b8")
        a.ink(ell(x, y, r), THIN_W, heavy=False)
    a.ink(glass, MID_W, heavy=False)
    band(a, arc(180, 222, 60, 60, 200, 250), 9, "#fff3dc")
    for x in (106, 180, 254):
        w = [(x + 9 * math.sin(k * .8), 46 - k * 5) for k in range(9)]
        a.brush(w, 19, INK, ends=(.6, .4), amp=.1)
        a.brush(w, 8, "#eef3fa", ends=(.6, .4), amp=.1)
    return a


def giant_porridge():
    a = new()
    spoon = [(250, 150), (326, 22)]
    a.brush(spoon, 40, INK, ends=(1, 1), amp=.2)
    pot = smooth([(36, 168, 1), (324, 168, 1), (312, 250), (252, 322), (180, 334), (108, 322), (48, 250)])
    goo = smooth([(34, 172), (50, 128), (100, 116), (140, 88), (196, 104), (246, 96), (306, 128), (328, 172), (296, 190), (284, 236), (262, 236), (252, 192), (180, 200), (128, 196), (118, 262), (92, 262), (84, 196), (52, 192)])
    outline(a, [pot, goo])
    a.brush(spoon, 21, WOOD[1], ends=(1, 1), amp=.2)
    a.brush(move(spoon, dx=-3, dy=-2), 9, WOOD[2], ends=(1, 1), amp=.2)
    a.fill(pot, SKY[1])
    a.fill(clip(pot, ell(156, 220, 128, 120)), SKY[0])
    for k in range(6):
        x = 74 + k * 44
        t = clip(pot, [(x - 16, 300 - abs(k - 2.5) * 13), (x + 16, 300 - abs(k - 2.5) * 13), (x, 272 - abs(k - 2.5) * 13)])
        a.fill(t, "#fff7e2")
    a.ink(pot, MID_W, heavy=False)
    a.fill(goo, "#d9b67c")
    a.fill(clip(goo, ell(160, 128, 150, 66)), "#f6dfae")
    band(a, [(80, 142), (110, 134), (146, 108)], 11, "#fff6dc")
    a.ink(goo, MID_W, heavy=False)
    butter = [(168, 116), (214, 108), (226, 132), (180, 142)]
    a.ink(butter, MID_W * 1.1, heavy=False)
    a.fill(butter, "#ffd84a")
    for x, y, r in ((116, 154, 11), (258, 146, 13), (150, 164, 7)):
        a.fill(ell(x, y, r), "#fff6dc")
        a.ink(ell(x, y, r), THIN_W * 1.1, heavy=False)
    up = [(180, 214), (214, 250), (194, 250), (194, 290), (166, 290), (166, 250), (146, 250)]
    a.fill(up, GOLD[0])
    a.ink(up, MID_W, heavy=False)
    return a


def photocopier():
    a = new()
    body_ = smooth([(40, 164, 1), (300, 164, 1), (304, 334, 1), (36, 334, 1)])
    deck = [(28, 128), (312, 128), (312, 170), (28, 170)]
    lid = [(44, 118), (300, 40), (314, 74), (60, 134)]
    papers = [move([(74, 238), (170, 238), (170, 356), (74, 356)], dx=k * 34, dy=-k * 3, rot=-10 + k * 10, about=(122, 296)) for k in range(3)]
    outline(a, [lid, deck, body_])
    glow = [(60, 128), (300, 128), (320, 80), (70, 132)]
    a.fill(glow, "#8effc0")
    lit(a, lid, IRON, half(0, 82, -17, True))
    lit(a, body_, TIN, half(262, 0, 90, False))
    lit(a, deck, IRON, half(0, 148, 0, True))
    line(a, [(58, 136), (222, 136)], 9, "#c8ffe0")
    for k, c in enumerate((RED[0], GOLD[0], "#46c078")):
        a.fill(ell(252 + k * 20, 150, 7), c)
        a.ink(ell(252 + k * 20, 150, 7), THIN_W, heavy=False)
    slot = [(62, 208), (278, 208), (278, 244), (62, 244)]
    a.fill(slot, "#1f1c2e")
    a.ink(slot, MID_W * .8, heavy=False)
    outline(a, papers, OUT_W * .8)
    for k, p in enumerate(papers):
        a.fill(p, ("#e6dcc2", "#f3ead2", "#fffbef")[k])
        a.ink(p, MID_W * .8, heavy=False)
        Q = lambda pts, k=k: move(pts, dx=k * 34, dy=-k * 3, rot=-10 + k * 10, about=(122, 296))
        s = Q(star(122, 288, 30, 0, 5, .48))
        a.fill(s, GOLD[(1, 0, 0)[k]])
        a.ink(s, MID_W * .7, heavy=False)
        line(a, Q([(94, 334), (150, 334)]), 6, "#8a7a9a")
    return a


ICONS = {"grandma_scarf": grandma_scarf, "gull": gull, "hound": hound, "king": king,
         "troll": troll, "inky": inky, "bucket": bucket, "skull": skull,
         "moth": moth, "chilli": chilli, "yeti": yeti, "chameleon": chameleon,
         "platypus": platypus, "orange": orange, "var_screen": var_screen,
         "rabbit_foot": rabbit_foot, "magic_sponge": magic_sponge, "captain_armband": captain_armband,
         "spare_kit": spare_kit, "rusty_trophy": rusty_trophy, "golden_boot": golden_boot,
         "battering_ram": battering_ram, "air_horn": air_horn, "boxing_glove": boxing_glove, "race_flag": race_flag,
         "springy_laces": springy_laces, "disco_ball": disco_ball, "paper_pads": paper_pads, "lucky_socks": lucky_socks,
         "dented_post": dented_post, "underdog_collar": underdog_collar, "first_aid": first_aid, "chewed_die": chewed_die, "snooze_button": snooze_button, "soggy_pretzel": soggy_pretzel, "jukebox": jukebox, "egg_timer": egg_timer, "big_clock": big_clock, "boil_wash": boil_wash, "giant_porridge": giant_porridge, "photocopier": photocopier}


def build(game_dir, card_dir, ids=None):
    os.makedirs(game_dir, exist_ok=True)
    os.makedirs(card_dir, exist_ok=True)
    for id_, f in ICONS.items():
        if ids and id_ not in ids:
            continue
        a = f()
        fit(a)
        a.save(os.path.join(game_dir, id_ + ".svg"))
        card(a).save(os.path.join(card_dir, id_ + ".svg"))
        print("drew", id_)


if __name__ == "__main__":
    build(sys.argv[1], sys.argv[2], sys.argv[3:])
