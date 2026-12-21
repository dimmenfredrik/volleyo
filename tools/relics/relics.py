"""Relic icons in the Oddballs style: the same wobbly ink and flat shade as the figures.
    python tools/relics/relics.py OUT_DIR
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "figures"))
from oddball_lib import Art, INK, blob, ell, tube, clip, move, smooth, star, wobble

RED = ("#e2463b", "#a92b25")
CREAM = ("#fff3d6", "#e3cfa4")
MUSTARD = ("#f2b632", "#c98b12")
SIZE = (360, 360)


def stripe(x0, y0, x1, y1, w):
    """A band across a tail, from one side to the other: a long thin quad, wide enough to cross it."""
    import math
    dx, dy = x1 - x0, y1 - y0
    n = math.hypot(dx, dy)
    ox, oy = -dy / n * w / 2, dx / n * w / 2
    return [(x0 - ox, y0 - oy), (x1 - ox, y1 - oy), (x1 + ox, y1 + oy), (x0 + ox, y0 + oy)]


OUTER, INNER, FINE = 14, 4, 2.6   # the silhouette, edges inside it, details


def knit(a, pts, color="#8e231e"):
    for x, y in pts:
        a.brush([(x - 6, y - 4), (x, y + 3), (x + 6, y - 4)], FINE, color)


def scarf():
    a = Art("head")
    a.size = SIZE
    a.fill(ell(180, 186, 150, 150), "#ffe9a8")
    a.fill(ell(180, 186, 118, 118), "#fff4cf")
    back = tube([(96, 120), (130, 74), (190, 62), (250, 76), (272, 118)], (30, 30, 30, 30, 30), .7, 2)
    right = tube([(236, 140), (250, 196), (246, 250), (254, 296)], (30, 31, 31, 30), .8, 4, caps=(True, False))
    front = tube([(92, 124), (130, 160), (190, 170), (244, 150), (272, 118)], (30, 31, 32, 31, 30), .7, 3)
    left = tube([(170, 168), (150, 218), (118, 262), (104, 304)], (32, 32, 31, 30), .8, 5, caps=(True, False))
    knot = blob([(150, 150), (186, 140), (212, 156), (206, 190), (170, 198), (146, 180)], 1.0, 7)
    fringes = []
    for (x, y, dx, seed) in ((254, 300, 6, 20), (104, 308, -6, 10)):
        for i in range(6):
            sx = x + (i - 2.5) * 9.5
            fringes.append(tube([(sx, y - 4), (sx + dx * .3 + (i % 2) * 2, y + 14), (sx + dx + (i % 3) * 2, y + 30)], (4, 3.6, 3), .4, seed + i))
    # 1. one thick line around the whole silhouette, drawn once under everything
    for p in [back, right, front, left, knot] + fringes:
        a.ink(p, OUTER, heavy=False)
    # 2. flat colour with one shade, each part with a thin edge where it overlaps another
    a.shape(back, ("#b8342d", "#8e231e"), None, 0)
    a.shape(right, RED, (222, 200, 40, 160), 0,
            [(stripe(200, 214, 300, 204, 16), CREAM[0]), (stripe(200, 240, 300, 232, 10), MUSTARD[0]),
             (stripe(200, 264, 300, 258, 16), CREAM[0])])
    a.ink(right, INNER, heavy=False)
    for f in fringes:
        a.shape(f, CREAM, None, 0)
    a.shape(front, RED, (170, 130, 120, 40), 0)
    a.ink(front, INNER, heavy=False)
    a.shape(left, RED, (150, 210, 40, 150), 0,
            [(stripe(60, 236, 200, 262, 16), CREAM[0]), (stripe(60, 262, 200, 286, 10), MUSTARD[0]),
             (stripe(60, 284, 200, 308, 14), CREAM[0])])
    a.ink(left, INNER, heavy=False)
    a.shape(knot, RED, (176, 160, 26, 22), 0)
    a.ink(knot, INNER, heavy=False)
    # 3. fine details: folds, knitting, the darn, the fringe tips
    a.brush([(164, 156), (170, 176), (166, 192)], FINE * 1.4)
    a.brush([(196, 154), (192, 172), (196, 188)], FINE * 1.4)
    knit(a, [(244, 170), (250, 190), (240, 288), (160, 160), (200, 164), (228, 152), (160, 204), (140, 232), (118, 120), (150, 96)])
    for k in range(4):   # ribbing along the back of the loop
        a.brush([(140 + k * 30, 70 - (k % 2) * 4), (144 + k * 30, 90 - (k % 2) * 4)], FINE, "#7a1d19")
    patch = blob([(206, 60), (232, 58), (234, 82), (208, 86)], .6, 9)
    a.shape(patch, ("#6db544", "#468a2c"), None, INNER)
    for k in range(3):
        a.brush([(212 + k * 8, 64), (213 + k * 8, 80)], FINE, "#fff3d6")
    for x, y, r in ((300, 70, 16), (62, 250, 11), (300, 300, 9)):
        a.shape(star(x, y, r, 0, 4, .35), MUSTARD[0], None, INNER)
    return a


import math


def along(pts, step):
    """Points with their direction along a centre line, every `step` px."""
    mid = smooth(pts, False, 2)
    out, s, nxt = [], 0.0, step / 2
    for i in range(1, len(mid)):
        seg = math.dist(mid[i], mid[i - 1])
        s += seg
        if s >= nxt:
            dx, dy = mid[i][0] - mid[i - 1][0], mid[i][1] - mid[i - 1][1]
            n = math.hypot(dx, dy) or 1
            out.append((mid[i], (dx / n, dy / n)))
            nxt += step
    return out


def stitches(a, pts, r, color, step=13, cols=3, skip=()):
    """Knitted V stitches in columns down a tube: the texture that makes it read as wool."""
    for k, ((x, y), (dx, dy)) in enumerate(along(pts, step)):
        if any(lo <= k < hi for lo, hi in skip):
            continue
        nx, ny = -dy, dx
        for c in range(cols):
            o = (c - (cols - 1) / 2) * (2 * r * .8 / cols)
            cx, cy = x + nx * o, y + ny * o
            w = r * .8 / cols * .9
            a.brush([(cx - nx * w - dx * 3, cy - ny * w - dy * 3), (cx + dx * 3, cy + dy * 3), (cx + nx * w - dx * 3, cy + ny * w - dy * 3)],
                    FINE * .8, color)


def light(a, pts, r, side=1, w=5, color="#ff8a7a"):
    """A rim of light along one side of a tube."""
    line = [(x + -dy * r * .62 * side, y + dx * r * .62 * side) for (x, y), (dx, dy) in along(pts, 8)]
    if len(line) > 2:
        a.brush(line, w, color)


def yarn(a, x, y, r):
    ball = ell(x, y, r, r * .92, 0, .8, 31)
    a.ink(ball, OUTER, heavy=False)
    for nx0, ny0, nx1, ny1 in ((x - r * .2, y - r * .3, x - r * 1.6, y - r * 2.2), (x + r * .3, y - r * .4, x + r * 1.3, y - r * 2.4)):
        needle = tube([(nx0, ny0), (nx1, ny1)], (4.5, 4), .3, 33)
        a.ink(needle, OUTER * .7, heavy=False)
    for nx0, ny0, nx1, ny1 in ((x - r * .2, y - r * .3, x - r * 1.6, y - r * 2.2), (x + r * .3, y - r * .4, x + r * 1.3, y - r * 2.4)):
        needle = tube([(nx0, ny0), (nx1, ny1)], (4.5, 4), .3, 33)
        a.shape(needle, ("#d9d2c6", "#a89f92"), None, 0)
        a.shape(ell(nx1, ny1, 7, 7), MUSTARD, None, INNER)
    a.shape(ball, RED, (x - r * .3, y - r * .3, r * .9, r * .9), 0)
    for k in range(5):
        ang = -1.1 + k * .5
        a.brush([(x + math.cos(ang) * r * .9, y + math.sin(ang) * r * .9), (x + math.cos(ang + 1.6) * r * .3, y + math.sin(ang + 1.6) * r * .3),
                 (x + math.cos(ang + 2.6) * r * .9, y + math.sin(ang + 2.6) * r * .9)], FINE, "#8e231e")
    a.ink(ball, INNER, heavy=False)
    a.brush([(x + r * .9, y + r * .3), (x + r * 1.4, y + r * .7), (x + r * 1.9, y + r * .5)], FINE * 1.3, "#a92b25")


def scarf2(kind):
    a = Art("head")
    a.size = SIZE
    a.fill(ell(180, 186, 150, 150), "#ffe9a8")
    a.fill(ell(180, 186, 118, 118), "#fff4cf")
    k = .82 if kind == "yarn" else 1.0
    S = lambda pts: [(180 + (x - 180) * k + (24 if kind == "yarn" else 0), 40 + (y - 40) * k) for x, y in pts]
    P = {"back": S([(96, 120), (130, 74), (190, 62), (250, 76), (272, 118)]),
         "right": S([(236, 140), (250, 196), (246, 250), (254, 296)]),
         "front": S([(92, 124), (130, 160), (190, 170), (244, 150), (272, 118)]),
         "left": S([(170, 168), (150, 218), (118, 262), (104, 304)])}
    R = 30 * k
    back = tube(P["back"], [R] * 5, .7, 2)
    right = tube(P["right"], [R] * 4, .8, 4, caps=(True, False))
    front = tube(P["front"], [R] * 5, .7, 3)
    left = tube(P["left"], [R * 1.05] * 4, .8, 5, caps=(True, False))
    knot = blob(S([(150, 150), (186, 140), (212, 156), (206, 190), (170, 198), (146, 180)]), 1.0, 7)
    ends = (P["right"][-1], P["left"][-1])
    fringes = []
    for (x, y), dx, seed in ((ends[0], 6, 20), (ends[1], -6, 10)):
        for i in range(6):
            sx = x + (i - 2.5) * 9.5 * k
            fringes.append(tube([(sx, y - 4), (sx + dx * .3 + (i % 2) * 2, y + 14 * k), (sx + dx + (i % 3) * 2, y + 30 * k)], (4, 3.6, 3), .4, seed + i))
    if kind == "shadow":
        a.fill(ell(186, 330, 110, 14), "#e8c97a")
    for p in [back, right, front, left, knot] + fringes:
        a.ink(p, OUTER, heavy=False)
    def bands(x0, y0, x1, y1):
        dy = (y1 - y0)
        return [(stripe(x0 - 60, y0 + dy * .0, x1 + 60, y0 + dy * .0 - 8, 16 * k), CREAM[0]),
                (stripe(x0 - 60, y0 + dy * .35, x1 + 60, y0 + dy * .35 - 8, 10 * k), MUSTARD[0]),
                (stripe(x0 - 60, y0 + dy * .7, x1 + 60, y0 + dy * .7 - 8, 14 * k), CREAM[0])]
    a.shape(back, ("#b8342d", "#8e231e"), None, 0)
    if kind != "plain":
        stitches(a, P["back"], R, "#7a1d19", 13 * k)
    rx, ry = P["right"][-1]
    a.shape(right, RED, (rx - 14, ry - 90 * k, 40 * k, 160 * k), 0, bands(rx - 40, ry - 82 * k, rx + 40, ry - 30 * k))
    if kind != "plain":
        stitches(a, P["right"], R, "#8e231e", 13 * k)
        light(a, P["right"], R, -1, 4 * k)
    a.ink(right, INNER, heavy=False)
    for f in fringes:
        a.shape(f, CREAM, None, 0)
        a.ink(f, FINE, heavy=False)
    a.shape(front, RED, (170 * k + 30, 130 * k + 10, 120 * k, 40 * k), 0)
    if kind != "plain":
        stitches(a, P["front"], R, "#8e231e", 13 * k)
        light(a, P["front"], R, -1, 5 * k)
    a.ink(front, INNER, heavy=False)
    lx, ly = P["left"][-1]
    a.shape(left, RED, (lx + 46 * k, ly - 94 * k, 40 * k, 150 * k), 0, bands(lx - 40, ly - 72 * k, lx + 60, ly - 20 * k))
    if kind != "plain":
        stitches(a, P["left"], R * 1.05, "#8e231e", 13 * k)
        light(a, P["left"], R * 1.05, 1, 5 * k)
    a.ink(left, INNER, heavy=False)
    a.shape(knot, RED, S([(176, 160)])[0] + (26 * k, 22 * k), 0)
    a.ink(knot, INNER, heavy=False)
    kx, ky = S([(180, 170)])[0]
    a.brush([(kx - 16 * k, ky - 14 * k), (kx - 10 * k, ky + 6 * k), (kx - 14 * k, ky + 22 * k)], FINE * 1.4)
    a.brush([(kx + 16 * k, ky - 16 * k), (kx + 12 * k, ky + 2 * k), (kx + 16 * k, ky + 18 * k)], FINE * 1.4)
    if kind != "plain":
        a.brush([(kx - 4 * k, ky - 18 * k), (kx + 6 * k, ky - 22 * k)], 4, "#ff8a7a")
    px, py = S([(220, 72)])[0]
    patch = blob([(px - 14 * k, py - 12 * k), (px + 12 * k, py - 14 * k), (px + 14 * k, py + 10 * k), (px - 12 * k, py + 14 * k)], .6, 9)
    a.shape(patch, ("#6db544", "#468a2c"), None, INNER)
    for i in range(3):
        a.brush([(px - 8 * k + i * 8 * k, py - 8 * k), (px - 7 * k + i * 8 * k, py + 8 * k)], FINE, "#fff3d6")
    if kind == "yarn":
        yarn(a, 92, 288, 34)
    if kind == "shadow":   # a little heart tag on a string
        hx, hy = S([(268, 168)])[0]
        a.brush([(kx + 20, ky + 4), (hx - 4, hy - 20)], FINE * 1.2)
        heart = blob([(hx, hy - 6), (hx + 10, hy - 20), (hx + 24, hy - 12), (hx + 18, hy + 6), (hx, hy + 22, 1), (hx - 18, hy + 6), (hx - 24, hy - 12), (hx - 10, hy - 20)], .5, 40)
        a.ink(heart, OUTER * .8, heavy=False)
        a.shape(heart, ("#f2768b", "#c94f66"), (hx - 6, hy - 8, 14, 12), INNER)
    for x, y, r in ((300, 70, 16), (62, 250, 11), (300, 300, 9)):
        a.ink(star(x, y, r, 0, 4, .35), OUTER * .6, heavy=False)
        a.shape(star(x, y, r, 0, 4, .35), MUSTARD[0], None, 0)
    return a


# ---------- the final Grandma's Scarf ----------
# Three line weights: OUT_W only around the whole silhouette, MID_W where one part lies over
# another, THIN_W for details. Each part has a flat colour, one shade and one highlight band.
OUT_W, MID_W, THIN_W = 14, 5, 2.4
LIGHT = (-.6, -.8)          # towards the light: top left
# main, shade, highlight, and the stitch colour on each of them
WOOL = {"red": ("#e2463b", "#a92b25", "#ff7f66", "#b9332b", "#83201b", "#ec5a45"),
        "deep": ("#c23a31", "#8a231d", "#df5546", "#9a2a24", "#6b1814", "#c94a3d"),
        "cream": ("#fff3d6", "#e6cf9f", "#ffffff", "#e3cb98", "#c5aa76", "#f3e3bd"),
        "mustard": ("#f4b833", "#c98a12", "#ffd970", "#cf9418", "#9e6a0a", "#ebb53c")}


class Knit:
    """A knitted tube: its outline plus a frame along its centre line, so bands, stripes and
    stitches can be laid on it and bend with it. u runs across it, +1 on the lit side."""

    def __init__(self, pts, r, seed, caps=(True, True), amp=.7, wool="red"):
        """r is one radius, or (start, end) for a tube that widens along its length."""
        self.r0, self.r1 = (r, r) if isinstance(r, (int, float)) else r
        self.caps, self.wool, self.stripes = caps, wool, []
        mid = smooth(pts, False, 1.5)
        self.f, s = [], 0.0
        for i, p in enumerate(mid):
            if i:
                s += math.dist(p, mid[i - 1])
            a, b = mid[max(0, i - 1)], mid[min(len(mid) - 1, i + 1)]
            n = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
            self.f.append((s, p, ((b[0] - a[0]) / n, (b[1] - a[1]) / n)))
        self.L = s
        lean = sum(-t[1] * LIGHT[0] + t[0] * LIGHT[1] for _, _, t in self.f)
        self.side = 1 if lean > 0 else -1
        self.r = max(self.r0, self.r1)
        lo = [self.P(fs, -1) for fs, _, _ in self.f]
        hi = [self.P(fs, 1) for fs, _, _ in self.f]
        def cap(s, start, back):
            """A half circle round an end, from the edge point `start`, bulging out of the tube."""
            (x, y), (tx, ty) = self.at(s)
            r = self.rad(s)
            ux, uy = (start[0] - x) / r, (start[1] - y) / r
            m = max(6, int(r / 1.6))
            return [(x + r * (math.cos(3.14159 * k / m) * ux + back * math.sin(3.14159 * k / m) * tx),
                     y + r * (math.cos(3.14159 * k / m) * uy + back * math.sin(3.14159 * k / m) * ty)) for k in range(1, m)]
        e1 = cap(self.L, hi[-1], 1) if caps[1] else []
        e0 = cap(0, lo[0], -1) if caps[0] else []
        self.poly = wobble(hi + e1 + lo[::-1] + e0, amp, seed)

    def rad(self, s):
        return self.r0 + (self.r1 - self.r0) * min(1, max(0, s / (self.L or 1)))

    def at(self, s):
        f = self.f
        if s <= 0:
            _, p, t = f[0]
            return (p[0] + t[0] * s, p[1] + t[1] * s), t
        if s >= self.L:
            _, p, t = f[-1]
            return (p[0] + t[0] * (s - self.L), p[1] + t[1] * (s - self.L)), t
        lo, hi = 0, len(f) - 1
        while hi - lo > 1:
            m = (lo + hi) // 2
            lo, hi = (m, hi) if f[m][0] <= s else (lo, m)
        (s0, p0, t0), (s1, p1, t1) = f[lo], f[hi]
        k = (s - s0) / ((s1 - s0) or 1)
        return (p0[0] + (p1[0] - p0[0]) * k, p0[1] + (p1[1] - p0[1]) * k), t0

    def P(self, s, u, bow=0.0):
        """The point at length s and across-position u; bow bends cross lines round the tube."""
        (x, y), (tx, ty) = self.at(s + bow * (1 - u * u))
        o = u * self.rad(s) * self.side
        return (x - ty * o, y + tx * o)

    def region(self, s0, s1, u0, u1, bow=0.0, taper=False, raw=False):
        """A patch of the tube between two lengths and two across-positions; past a round end
        it is cut to the end's half disc."""
        L = self.L
        if not raw:
            out = []
            if s0 < 0 and self.caps[0]:
                out += [clip(p, ell(*self.at(0)[0], self.r0 - .3)) for p in self.region(s0, min(s1, 1.5), u0, u1, bow, raw=True)]
            if s1 > L and self.caps[1]:
                out += [clip(p, ell(*self.at(L)[0], self.r1 - .3)) for p in self.region(max(s0, L - 1.5), s1, u0, u1, bow, raw=True)]
            return self.region(max(s0, 0), min(s1, L), u0, u1, bow, taper, True) + out
        if s1 - s0 < .5:
            return []
        n = max(2, int((s1 - s0) / 2))
        us = [u0 + (u1 - u0) * j / 6 for j in range(7)]
        def side(u, rev):
            out = []
            for i in range(n + 1):
                t = i / n
                v = u
                if taper:
                    c, h = (u0 + u1) / 2, (u1 - u0) / 2 * math.sin(math.pi * t) ** .6
                    v = c + h * (1 if u == u1 else -1)
                out.append(self.P(s0 + (s1 - s0) * t, v, bow))
            return out[::-1] if rev else out
        return [[self.P(s0, u, bow) for u in us] + side(u1, False) + [self.P(s1, u, bow) for u in us[::-1]] + side(u0, True)]

    def paint(self, a, streaks=((.1, .62), (.7, .82))):
        """Flat wool, a shade band on the dark side, a highlight band on the lit side, stripes."""
        main, shade, lit = WOOL[self.wool][:3]
        a.fill(self.poly, main)
        span = (-self.r0 * 1.2, self.L + self.r1 * 1.2)
        for p in self.region(*span, -1, -.18):
            a.fill(p, shade)
        for s0, s1 in streaks:
            for p in self.region(self.L * s0, self.L * s1, .3, .78, taper=True):
                a.fill(p, lit)
        for s0, s1, wool, bow in self.stripes:
            m, sh, li = WOOL[wool][:3]
            for p in self.region(s0, s1, -1, 1, bow):
                a.fill(p, m)
            for p in self.region(s0, s1, -1, -.18, bow):
                a.fill(p, sh)
            for c0, c1 in streaks:
                lo, hi = max(s0, self.L * c0), min(s1, self.L * c1)
                if hi > lo:
                    t0, t1 = (lo - self.L * c0) / (self.L * (c1 - c0)), (hi - self.L * c0) / (self.L * (c1 - c0))
                    w0, w1 = (math.sin(math.pi * t0) ** .6 * .24, math.sin(math.pi * t1) ** .6 * .24)
                    w = max(w0, w1)
                    if w > .05:
                        for p in self.region(lo, hi, .54 - w, .54 + w, bow):
                            a.fill(p, li)
        self.streaks = streaks

    def wool_at(self, s, u):
        """The stitch colour for the wool under a point."""
        wool = self.wool
        for s0, s1, w, bow in self.stripes:
            b = bow * (1 - u * u)
            if s0 + b <= s <= s1 + b:
                wool = w
        c = WOOL[wool]
        if u < -.18:
            return c[4]
        for c0, c1 in self.streaks:
            if self.L * c0 < s < self.L * c1 and .3 < u < .78:
                return c[5]
        return c[3]

    def knit(self, a, step=11, cols=5, s0=None, s1=None, bow=4):
        """Columns of V stitches round the tube: narrower near the edges, as on a cylinder."""
        s0 = step / 2 if s0 is None else s0
        s1 = self.L - 4 if s1 is None else s1
        for j in range(cols):
            th = -1.15 + 2.3 * (j + .5) / cols
            u, w = math.sin(th), .5 * math.cos(th) * 2.0 / cols
            s = s0 + (j % 2) * step / 2
            while s < s1:
                b = bow * (1 - u * u)
                c = self.P(s, u, bow)
                inside = all(math.dist(c, self.at(e)[0]) < self.rad(e) - 5 for e, cut in ((0, s + b < 0), (self.L, s + b > self.L)) if cut)
                if not inside or not (self.caps[0] or s + b >= 0) or not (self.caps[1] or s + b <= self.L):
                    s += step
                    continue
                col = self.wool_at(s + b, u)
                pts = [self.P(s - 3, u - w * .9, bow), self.P(s + 2.5, u, bow), self.P(s - 3, u + w * .9, bow)]
                a.brush(pts, THIN_W * .85, col, ends=(.5, .5), amp=.2)
                s += step

    def edge(self, a, w=MID_W):
        a.ink(self.poly, w, heavy=False)


def heart_poly(x, y, k, rot=0):
    pts = []
    for i in range(72):
        t = 6.28318 * i / 72
        pts.append((16 * math.sin(t) ** 3, -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))))
    return wobble(move([(x + px * k, y + py * k) for px, py in pts], rot=rot, about=(x, y)), .5, 41)


class Tassel:
    """A fringe tassel: a soft bundle of yarn, tied just under the hem, that flares out and
    ends in three rounded strands."""

    def __init__(self, top, ang, length, seed):
        self.d = (math.cos(ang), math.sin(ang))
        dx, dy = self.d
        self.n = (-dy, dx)
        nx, ny = self.n
        x, y = top
        sway = math.sin(seed * 1.7) * 3
        self.P = P = lambda t, o=0.0: (x + dx * length * t + nx * (o + sway * t * t), y + dy * length * t + ny * (o + sway * t * t))
        self.W = W = lambda t: 6.4 + 6.0 * max(0, t) ** 1.5
        left = [P(t / 10, -W(t / 10)) for t in range(-2, 10)]
        right = [P(t / 10, W(t / 10)) for t in range(9, -3, -1)]
        bottom = []
        w = W(.95)
        for k in range(3):                       # three rounded strand ends
            c = -w + w * 2 * (k + .5) / 3
            r = w / 3
            drop = (.06 if k == 1 else .0) + (.02 if k == 0 else 0)
            for m in range(1, 8):
                a_ = 3.14159 * m / 8
                bottom.append(P(.95 + drop + math.sin(a_) * r / length * 1.4, c - math.cos(a_) * r))
        top = [P(-.2 - math.sin(3.14159 * m / 8) * 6.4 / length, math.cos(3.14159 * m / 8) * 6.4) for m in range(1, 8)]
        self.body = wobble(left + bottom + right + top, .4, seed)

    def outline(self, a):
        a.ink(self.body, 9, heavy=False)

    def draw(self, a):
        P, W = self.P, self.W
        cream = WOOL["cream"]
        a.fill(self.body, cream[0])
        # shade down one side, a light strand down the other
        a.fill(clip(self.body, [P(-.3, W(0) * .25), P(-.3, 14), P(1.3, 14), P(1.3, W(1) * .25)]), cream[1])
        a.brush([P(.36, -3), P(.6, -4.6), P(.86, -6)], 3, cream[2], ends=(.3, .3), amp=.1)
        for o, col in ((-.4, cream[3]), (.55, cream[4])):        # the strands inside the bundle
            a.brush([P(.38, W(.38) * o), P(.64, W(.64) * o), P(.92, W(.92) * o)], THIN_W * .9, col, ends=(.2, .8), amp=.1)
        for k in (1, 2):                                          # splits between the strand ends
            c = -W(.95) + W(.95) * 2 * k / 3
            a.brush([P(.88, c * .95), P(1.0, c)], THIN_W * .9, INK, ends=(.2, .8), amp=.1)
        a.ink(self.body, MID_W * .65, heavy=False)
        # the mustard tie round its neck
        tie = clip(self.body, [P(.2, -16), P(.2, 16), P(.3, 16), P(.3, -16)])
        a.fill(tie, WOOL["mustard"][0])
        a.fill(clip(tie, [P(.15, 2), P(.15, 16), P(.35, 16), P(.35, 2)]), WOOL["mustard"][1])
        for t in (.2, .3):
            a.brush([P(t, -W(t) + .5), P(t, W(t) - .5)], THIN_W, INK, ends=(.6, .6), amp=.1)


def scarf_final(card=True):
    """card=False draws the scarf alone on a clear background, for the icons in the game."""
    a = Art("head")
    a.size = SIZE
    # the glow behind it
    if card:
        a.fill(ell(180, 182, 152, 152), "#ffe7a0")
        a.fill(ell(180, 182, 122, 122), "#fff4cf")
    # the parts, back to front
    back = Knit([(94, 124), (124, 76), (186, 58), (250, 72), (274, 120)], 30, 2, wool="deep")
    right = Knit([(232, 150), (246, 200), (243, 248), (252, 288)], (29, 35), 4, caps=(True, False))
    front = Knit([(94, 124), (128, 162), (188, 174), (244, 154), (274, 120)], 31, 3)
    left = Knit([(176, 174), (154, 220), (126, 258), (110, 292)], (30, 36), 5, caps=(True, False))
    knot = Knit([(170, 182), (186, 175), (200, 167)], 34, 7)
    for t in (right, left):
        L = t.L
        t.stripes = [(L - 88, L - 74, "cream", 5), (L - 68, L - 59, "mustard", 5), (L - 53, L - 39, "cream", 5)]
    tassels = []
    for t, seed in ((right, 20), (left, 10)):
        _, (tx, ty) = t.at(t.L)
        base = math.atan2(ty, tx)
        for j, u in enumerate((-.6, 0, .6)):
            tassels.append(Tassel(t.P(t.L - 1, u), base - u * t.side * .32, 46 + (j == 1) * 4, seed + j))
    # heart tag on its string
    hx, hy = 191, 266
    heart = heart_poly(hx, hy, 1.85, -8)
    string = smooth([(190, 196), (181, 216), (186, 236), (189, 244)], False, 2)
    # shadow on the ground
    if card:
        a.fill(ell(184, 336, 116, 12), "#ecc97c")
        a.fill(ell(184, 336, 80, 7), "#ddb660")
    # 1. one thick line around the whole silhouette, under everything
    for p in (back.poly, right.poly, front.poly, left.poly, knot.poly, heart):
        a.ink(p, OUT_W, heavy=False)
    for t in tassels:
        t.outline(a)
    a.ink(string, OUT_W * .55, closed=False, heavy=False)
    # 2. each part: flat colour, shade, highlight, knitting, a medium edge where it overlaps
    back.paint(a, ((.16, .56), (.62, .72)))
    back.knit(a, 11, 5)
    (px, py), _ = back.at(back.L * .68)      # the green darn on the back of the loop
    px, py = px - 2, py - 2
    patch = blob([(px - 15, py - 12), (px + 13, py - 15), (px + 16, py + 10), (px - 11, py + 14)], .6, 9)
    a.fill(patch, "#5fae3c")
    a.fill(clip(patch, ell(px - 4, py - 4, 15, 13)), "#79c853")
    for i in range(5):
        a.brush([(px - 10 + i * 5, py - 12 + i * .5), (px - 9 + i * 5, py + 11 + i * .5)], THIN_W * .8, "#3f8226", amp=.2)
    for i in range(4):
        a.brush([(px - 12, py - 7 + i * 5), (px + 12, py - 9 + i * 5)], THIN_W * .7, "#a7e07e", amp=.2)
    a.ink(patch, MID_W * .8, heavy=False)
    for i in range(10):          # whip stitches over its edge
        t = 6.28 * i / 10
        cx, cy = px + 15 * math.cos(t), py + 13 * math.sin(t)
        a.brush([(cx - 2.5 * math.cos(t + .6), cy - 2.5 * math.sin(t + .6)), (cx + 3.5 * math.cos(t + .6), cy + 3.5 * math.sin(t + .6))],
                THIN_W, "#fff3d6", ends=(.6, .6), amp=.1)
    back.edge(a)
    for t in tassels[:3]:
        t.draw(a)
    right.paint(a)
    right.knit(a)
    right.edge(a)
    front.paint(a, ((.08, .5), (.58, .7)))
    front.knit(a)
    front.edge(a)
    for t in tassels[3:]:
        t.draw(a)
    left.paint(a)
    left.knit(a)
    left.edge(a)
    knot.paint(a, ((.05, .45),))
    knot.knit(a, 10, 5, s0=-28, s1=knot.L * .5)
    # the end of the scarf folded over the knot: its shadow, then the flap with its own light
    cut = knot.L * .5
    for p in knot.region(cut - 9, cut + 2, -1, 1, -6):
        a.fill(p, WOOL["red"][1])
    for p in knot.region(cut, knot.L + 40, -1, 1, -6):
        a.fill(p, WOOL["red"][0])
    for p in knot.region(cut, knot.L + 40, -1, -.25, -6):
        a.fill(p, WOOL["red"][1])
    for p in knot.region(cut + 4, knot.L + 6, .3, .8, -6, taper=True):
        a.fill(p, WOOL["red"][2])
    knot.knit(a, 10, 5, s0=cut + 6, s1=knot.L + 30, bow=-6)
    a.brush([knot.P(cut, u, -6) for u in (-.98, -.6, -.2, .2, .6, .98)], MID_W, INK, ends=(.4, .4), amp=.3)
    for s_, u0, u1 in ((cut - 14, -.9, -.4), (cut - 16, .35, .85)):   # bunching beside the fold
        a.brush([knot.P(s_ + 4, u0, -6), knot.P(s_, (u0 + u1) / 2, -6), knot.P(s_ + 3, u1, -6)], THIN_W * 1.2, INK, ends=(.3, .3), amp=.2)
    knot.edge(a)
    # the heart tag and its string
    a.brush(string, 3.2, WOOL["mustard"][0], ends=(1, 1), amp=.1)
    a.fill(heart, "#c94f66")
    a.fill(clip(heart, ell(hx - 8, hy - 10, 34, 30)), "#f2768b")
    a.brush([(hx - 21, hy - 5), (hx - 19, hy - 15), (hx - 11, hy - 19)], 6, "#ffb3c1", ends=(.4, .4), amp=.2)
    inner = move(heart, about=(hx, hy + 2), k=.74)
    for i in range(0, len(inner), 6):
        a.brush([inner[i], inner[(i + 2) % len(inner)]], THIN_W, "#fff3d6", ends=(.7, .7), amp=.05)
    a.ink(heart, MID_W, heavy=False)
    a.fill(ell(hx - 2, hy - 14, 5.5), INK)
    a.fill(ell(hx - 2, hy - 14, 3.4), WOOL["mustard"][0])
    a.fill(ell(hx - 2, hy - 14, 1.6), INK)
    # sparkles
    for x, y, r in () if not card else ((308, 62, 17), (52, 236, 12), (312, 296, 10), (60, 64, 8)):
        s = star(x, y, r, 0, 4, .32)
        a.ink(s, OUT_W * .55, heavy=False)
        a.fill(s, WOOL["mustard"][0])
        a.fill(star(x - r * .08, y - r * .08, r * .45, 0, 4, .4), "#fff3d6")
    return a


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    scarf().save(os.path.join(out, "scarf_v1.svg"))
    scarf_final().save(os.path.join(out, "grandma_scarf.svg"))
    for kind in ("knit", "yarn", "shadow"):
        scarf2(kind).save(os.path.join(out, "scarf_%s.svg" % kind))
    print("ok")
