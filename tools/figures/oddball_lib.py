"""Drawing helpers for the Oddballs look: wobbly ink, one flat shade, clipped patterns.

Every shape is a dense polygon, so stripes, shade, lids and teeth are clipped here in Python
and the SVG holds nothing but plain paths.
"""
import math
import random
import re

INK = "#17121c"
# Shirts, shorts and accessories are drawn in KEY. The game turns KEY into the colour of the
# team, or later of the player, so the characters' own colours never change. Keep every
# body colour well away from this pink (hue .86-.87).
KEY = ("#ff2fd2", "#a3128a")
HOME = KEY
NAVY = ("#2b4290", "#1c2a63")
BLUE = KEY
RED = KEY
AWAY = KEY
WHITE = ("#ffffff", "#c8d0e4")
MINT = ("#7df0c4", "#3fb894")
SIZE = {"head": (360, 360), "torso": (240, 220), "arm": (120, 130), "hand": (140, 150),
        "thigh": (120, 130), "foot": (170, 140), "back": (440, 360),
        "hat": (360, 300), "crest": (360, 300), "pack": (440, 360)}


# ---------- geometry ----------
def smooth(pts, closed=True, step=4.0):
    """Curve through the points. A third value marks a sharp corner."""
    n, out = len(pts), []
    for i in range(n if closed else n - 1):
        b, c = pts[i], pts[(i + 1) % n]
        a = pts[(i - 1) % n] if (closed or i > 0) else b
        d = pts[(i + 2) % n] if (closed or i < n - 2) else c
        if len(b) > 2:
            a = b
        if len(c) > 2:
            d = c
        span = math.hypot(c[0] - b[0], c[1] - b[1])
        m1 = [(c[k] - a[k]) / 2 for k in (0, 1)]
        m2 = [(d[k] - b[k]) / 2 for k in (0, 1)]
        for m in (m1, m2):                      # no overshoot beside long neighbours
            size = math.hypot(*m)
            if size > span * 1.1:
                m[0] *= span * 1.1 / size
                m[1] *= span * 1.1 / size
        count = max(2, int(span / step))
        for j in range(count):
            t = j / count
            h = (2 * t**3 - 3 * t**2 + 1, t**3 - 2 * t**2 + t, -2 * t**3 + 3 * t**2, t**3 - t**2)
            out.append(tuple(h[0] * b[k] + h[1] * m1[k] + h[2] * c[k] + h[3] * m2[k] for k in (0, 1)))
    if not closed:
        out.append(tuple(pts[-1][:2]))
    return out


def wobble(poly, amp=1.3, seed=1, closed=True):
    rnd = random.Random(seed)
    n = len(poly)
    long = sum(math.dist(poly[i], poly[i - 1]) for i in range(1, n)) or 1
    waves = [(max(1, round(long / w)), rnd.uniform(0, 6.28), rnd.uniform(.5, 1)) for w in (130, 70, 38)]
    out, s = [], 0.0
    for i in range(n):
        p, q = poly[i - 1 if (closed or i) else 0], poly[(i + 1) % n if closed else min(i + 1, n - 1)]
        dx, dy = q[0] - p[0], q[1] - p[1]
        size = math.hypot(dx, dy) or 1
        if i:
            s += math.dist(poly[i], poly[i - 1])
        o = amp * sum(a * math.sin(6.2832 * k * s / long + f) for k, f, a in waves) / 1.6
        out.append((poly[i][0] - dy / size * o, poly[i][1] + dx / size * o))
    return out


def blob(pts, amp=1.3, seed=1):
    return wobble(smooth(pts), amp, seed)


def ell(x, y, rx, ry=None, rot=0.0, amp=0.0, seed=1):
    ry = rx if ry is None else ry
    n = max(16, int((rx + ry) * .9))
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    out = []
    for i in range(n):
        a = 6.28318 * i / n
        u, v = rx * math.cos(a), ry * math.sin(a)
        out.append((x + u * c - v * s, y + u * s + v * c))
    return wobble(out, amp, seed) if amp else out


def clip(poly, window):
    """The part of any polygon inside a convex one (Sutherland-Hodgman)."""
    area = sum(window[i - 1][0] * window[i][1] - window[i][0] * window[i - 1][1] for i in range(len(window)))
    if area < 0:
        window = window[::-1]
    out = list(poly)
    for i in range(len(window)):
        a, b = window[i - 1], window[i]
        side = lambda p: (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        src, out = out, []
        for j in range(len(src)):
            p, q = src[j - 1], src[j]
            sp, sq = side(p), side(q)
            if (sp >= 0) != (sq >= 0):
                t = sp / (sp - sq)
                out.append((p[0] + t * (q[0] - p[0]), p[1] + t * (q[1] - p[1])))
            if sq >= 0:
                out.append(q)
        if not out:
            return []
    return out


def tube(pts, radii, amp=.8, seed=1, caps=(True, True)):
    """A limb along a centre line, with a radius at each point and round ends."""
    mid = smooth(pts, False, 4)
    n, left, right = len(mid), [], []
    marks = [0.0]
    for i in range(1, len(pts)):
        marks.append(marks[-1] + math.dist(pts[i][:2], pts[i - 1][:2]))
    s = 0.0
    total = sum(math.dist(mid[i], mid[i - 1]) for i in range(1, n))
    ends = []
    for i, p in enumerate(mid):
        if i:
            s += math.dist(p, mid[i - 1])
        u = s / total * marks[-1]
        k = 1
        while k < len(marks) - 1 and marks[k] < u:
            k += 1
        t = min(1, max(0, (u - marks[k - 1]) / ((marks[k] - marks[k - 1]) or 1)))
        t = t * t * (3 - 2 * t)
        r = radii[k - 1] + (radii[k] - radii[k - 1]) * t
        a, b = mid[max(0, i - 1)], mid[min(n - 1, i + 1)]
        ang = math.atan2(b[1] - a[1], b[0] - a[0])
        left.append((p[0] + r * math.sin(ang), p[1] - r * math.cos(ang)))
        right.append((p[0] - r * math.sin(ang), p[1] + r * math.cos(ang)))
        ends.append((p, r, ang))
    def cap(end, start):
        p, r, ang = end
        m = max(4, int(r / 1.6))
        return [(p[0] + r * math.cos(ang + start + 3.14159 * j / m), p[1] + r * math.sin(ang + start + 3.14159 * j / m))
                for j in range(1, m)]
    poly = left + (cap(ends[-1], -1.5708) if caps[1] else []) + right[::-1] + (cap(ends[0], 1.5708) if caps[0] else [])
    return wobble(poly, amp, seed)


def shag(pts, amp=12, tuft=26, seed=1, lean=.78):
    """A furry outline: tufts that hang downwards along a smooth closed shape."""
    rnd = random.Random(seed)
    base = smooth(pts, True, 2)
    n = len(base)
    acc = [0.0]
    for i in range(1, n + 1):
        acc.append(acc[-1] + math.dist(base[i % n], base[i - 1]))
    total = acc[-1]
    turn = 1 if sum(base[i - 1][0] * base[i][1] - base[i][0] * base[i - 1][1] for i in range(n)) > 0 else -1
    def at(s, o):
        s %= total
        lo = next(i for i in range(n) if acc[i + 1] >= s)
        p, q = base[lo], base[(lo + 1) % n]
        size = math.dist(p, q) or 1
        dx, dy = (q[0] - p[0]) / size, (q[1] - p[1]) / size
        t = (s - acc[lo]) / size
        return (p[0] + (q[0] - p[0]) * t + dy * o * turn, p[1] + (q[1] - p[1]) * t - dx * o * turn), dy
    out, s = [], 0.0
    count = max(5, round(total / tuft))
    cuts = sorted((i + rnd.uniform(-.22, .22)) * total / count for i in range(count))
    for i, s in enumerate(cuts):
        e = cuts[(i + 1) % count] + (total if i == count - 1 else 0)
        size, high = e - s, amp * rnd.uniform(.65, 1.25)
        down = at(s + size / 2, 0)[1] > 0
        valley = at(s, 0)[0]
        tip = at(s + size * (lean if down else 1 - lean), high)[0]
        bulge = at(s + size * (.38 if down else .62), high * .62)[0]
        out.append((*valley, 1))
        out += [bulge, (*tip, 1)] if down else [(*tip, 1), bulge]
    return smooth(out, True, 4)


def move(poly, dx=0, dy=0, rot=0, about=(0, 0), k=1.0):
    c, s = math.cos(math.radians(rot)) * k, math.sin(math.radians(rot)) * k
    return [(about[0] + (p[0] - about[0]) * c - (p[1] - about[1]) * s + dx,
             about[1] + (p[0] - about[0]) * s + (p[1] - about[1]) * c + dy, *p[2:]) for p in poly]


# ---------- canvas ----------
class Art:
    def __init__(self, part):
        self.size, self.out = SIZE[part], []

    def d(self, poly, closed=True):
        return "M" + "L".join("%.1f %.1f" % (p[0], p[1]) for p in poly) + ("Z" if closed else "")

    def fill(self, poly, color):
        if len(poly) > 2:
            self.out.append('<path d="%s" fill="%s"/>' % (self.d(poly), color))

    def ink(self, poly, w=8, color=INK, closed=True, heavy=True):
        """A line of nearly even width; the second pass makes the lower right a touch heavier."""
        base = '<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linejoin="round" stroke-linecap="round"/>'
        self.out.append(base % (self.d(poly, closed), color, w))
        if heavy and w >= 6:
            self.out.append(base % (self.d([(p[0] + .9, p[1] + 1.1) for p in poly], closed), color, w))

    def shape(self, poly, colors, lit=None, w=8, marks=()):
        """Flat colour, one shade shape (everything outside `lit`), clipped marks, ink on top."""
        if isinstance(colors, str):
            colors = (colors, colors)
        if lit is None:
            self.fill(poly, colors[0])
        else:
            self.fill(poly, colors[1])
            self.fill(clip(poly, ell(*lit)), colors[0])
        for window, color in marks:
            self.fill(clip(poly, window), color)
        if w:
            self.ink(poly, w)

    def union(self, polys, colors, lits=None, w=13):
        """Several shapes with one outline around them all."""
        for p in polys:
            self.ink(p, w, heavy=False)
            self.ink([(q[0] + .9, q[1] + 1.1) for q in p], w, heavy=False)
        for i, p in enumerate(polys):
            self.shape(p, colors, lits[i] if lits else None, 0)

    def brush(self, pts, w=7, color=INK, ends=(.35, .35), seed=3, amp=.6):
        """An ink stroke that thins out at its ends."""
        n = len(pts)
        radii = [w / 2 * (ends[0] + (1 - ends[0]) * min(1, 2.5 * i / (n - 1)) if i / (n - 1) < .5
                          else ends[1] + (1 - ends[1]) * min(1, 2.5 * (1 - i / (n - 1)))) for i in range(n)]
        self.fill(tube(pts, radii, amp, seed), color)

    def dot(self, x, y, r, color=INK, ry=None):
        self.fill(ell(x, y, r, ry), color)

    def save(self, path):
        w, h = self.size
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">\n' % (w, h, w, h))
            f.write("\n".join(self.out) + "\n</svg>\n")
        for row_ in self.out:                              # nothing may leave the canvas
            nums = [float(v) for v in re.findall(r"-?\d+\.\d", row_.split('"')[1])]
            pad = float((re.findall(r'stroke-width="([\d.]+)"', row_) or ["0"])[0]) / 2
            over = max(pad - min(nums), pad + max(nums[::2]) - w, pad + max(nums[1::2]) - h)
            if over > 0:
                print("over the edge by %.1f:" % over, path.split("/")[-1])
                break


# ---------- faces ----------
def half(x, y, tilt, above=True, size=400):
    """A huge box whose edge passes through (x, y)."""
    c, s = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
    k = -1 if above else 1
    return [(x - c * size, y - s * size), (x + c * size, y + s * size),
            (x + c * size - s * size * k, y + s * size + c * size * k),
            (x - c * size - s * size * k, y - s * size + c * size * k)]


def eye(a, x, y, rx, ry, look=(0, 0), pr=5.5, lid=0.0, tilt=0.0, skin="#888", low=0.0, low_tilt=0.0,
        white="#ffffff", w=7, seed=1, rot=0.0, pupil=INK):
    """A round stare. `lid` and `low` say how far the upper and lower lids close, 0..1."""
    ball = ell(x, y, rx, ry, rot, 1.2, seed)
    a.fill(ball, white)
    if pr:
        a.fill(clip(ball, ell(x + look[0], y + look[1], pr, pr * 1.08)), pupil)
    for share, t, above in ((lid, tilt, True), (low, low_tilt, False)):
        if share > 0:
            edge = y - ry + 2 * ry * share if above else y + ry - 2 * ry * share
            cover = clip(ball, half(x, edge, t, above))
            a.fill(cover, skin)
            c, s = math.cos(math.radians(t)), math.sin(math.radians(t))
            on = [p for p in cover if abs((p[1] - edge) * c - (p[0] - x) * s) < .05]
            if len(on) > 1:
                on.sort()
                a.ink([on[0], on[-1]], w * .95, closed=False, heavy=False)
    a.ink(ball, w)


def shut(a, x, y, rx, ry, skin, sag=.25, w=7, seed=1, lashes=0, tilt=0):
    """A closed eye: the lid over the ball, with one heavy crease low down."""
    ball = ell(x, y, rx, ry, 0, 1.2, seed)
    a.shape(ball, skin, None, w)
    y0 = y + ry * sag
    edge = rx * math.sqrt(max(0, 1 - sag * sag))
    line = move([(x - edge, y0), (x - edge * .5, y0 + ry * .24), (x, y0 + ry * .33), (x + edge * .5, y0 + ry * .24), (x + edge, y0)],
                rot=tilt, about=(x, y))
    a.ink(smooth(line, False), w * 1.05, closed=False)
    for i in range(lashes):
        u = (i + 1) / (lashes + 1) * 2 - 1
        bx, by = x + u * edge * .9, y0 + ry * .33 * (1 - u * u)
        a.ink([(bx, by), (bx + u * 7, by + 9)], 4.5, closed=False)


def spiral(a, x, y, r, turns=2.3, w=5, white="#ffffff", seed=1, spin=1, ow=7):
    a.shape(ell(x, y, r, r * 1.02, 0, 1.4, seed), white, None, ow)
    pts = []
    for i in range(46):
        t = i / 45
        ang = spin * t * turns * 6.283 + seed
        pts.append((x + math.cos(ang) * r * .8 * t, y + math.sin(ang) * r * .8 * t))
    a.ink(pts, w, closed=False, heavy=False)


def cross(a, x, y, r, w=9, seed=1):
    a.brush([(x - r, y - r * .9), (x, y + 1), (x + r, y + r)], w, seed=seed)
    a.brush([(x + r * .9, y - r), (x, y), (x - r, y + r * .9)], w, seed=seed + 1)


def squeeze(a, x, y, r, side=1, w=9, seed=1):
    """An eye screwed shut. side 1 draws >, -1 draws <."""
    a.brush([(x - r * side, y - r * .8), (x - r * .1 * side, y - r * .35), (x + r * side, y, 1)], w, ends=(.4, .9), seed=seed)
    a.brush([(x - r * side, y + r * .8), (x - r * .1 * side, y + r * .35), (x + r * side, y, 1)], w, ends=(.4, .9), seed=seed + 1)


def row(x0, x1, top, low, n, seed=1, gaps=(), slope=0.0, jag=.25):
    """Uneven teeth between two x values, hanging from `top` (or standing on it when low < top)."""
    rnd = random.Random(seed)
    cuts = [x0 + (x1 - x0) * (i + (rnd.uniform(-.2, .2) if 0 < i < n else 0)) / n for i in range(n + 1)]
    out = []
    for i in range(n):
        if i in gaps:
            continue
        a, b = cuts[i], cuts[i + 1]
        ya, yb = top + slope * (a - x0), top + slope * (b - x0)
        size = (low - top) * rnd.uniform(1 - jag, 1 + jag * .5)
        t = rnd.uniform(-.1, .1) * size
        out.append([(a, ya), (b, yb), (b - (b - a) * .1, yb + size + t), (a + (b - a) * .1, ya + size - t)])
    return out


def mouth(a, poly, teeth=(), tongue=None, inside="#4a1226", pink="#f2768b", enamel="#fffbe8", w=7, tw=4):
    a.fill(poly, inside)
    if tongue:
        tip = clip(poly, ell(*tongue))
        a.fill(tip, pink)
    for t in teeth:
        bit = clip(poly, t)
        if len(bit) > 2:
            a.fill(bit, enamel)
            a.ink(bit, tw, heavy=False)
    a.ink(poly, w)


def star(x, y, r, rot=0, n=5, inner=.45):
    return [(x + (r if i % 2 == 0 else r * inner) * math.sin(math.radians(rot) + math.pi * i / n),
             y - (r if i % 2 == 0 else r * inner) * math.cos(math.radians(rot) + math.pi * i / n)) for i in range(2 * n)]


def drop(a, x, y, r, color="#8fdcff", w=4.5, rot=0):
    a.shape(move(smooth([(x, y - r * 1.7, 1), (x + r * .8, y - r * .1), (x + r * .55, y + r * .8), (x - r * .55, y + r * .8), (x - r * .8, y - r * .1)]),
                 rot=rot, about=(x, y)), color, None, w)


def fly(a, x, y, flip=1, k=1.0):
    """The fly. It has been here for a while."""
    for dx, rot in ((-5, -28), (5, 24)):
        a.shape(ell(x + dx * k, y - 9 * k, 5.5 * k, 10 * k, rot), "#dff3ff", None, 3.2)
    a.fill(ell(x, y, 9 * k, 7 * k, 12 * flip), INK)
    a.dot(x + 6 * k * flip, y - 3 * k, 3 * k, "#ffffff")
    a.dot(x + 7 * k * flip, y - 3 * k, 1.3 * k)


# ---------- bodies ----------
def sleeve(a, kit, elbow=58, r0=19, r1=19, stripe=None, seed=1, out=3):
    """A short chunky sleeve from the shoulder to just past the elbow joint."""
    top = min(r0, 18)                           # keeps the round end inside the canvas
    poly = blob([(60 - r0, 26), (60 - r0 * .72, 24 - top * .72), (60, 24 - top), (60 + r0 * .72, 24 - top * .72), (60 + r0, 26),
                 (60 + r1 + out, elbow + 2, 1), (60, elbow + 7), (60 - r1 - out, elbow + 2, 1)], .8, seed)
    marks = []
    if stripe:
        marks = [([(0, elbow - 11), (120, elbow - 11), (120, elbow - 1), (0, elbow - 1)], stripe)]
    a.shape(poly, kit, (60 + r0 * .75, 30, r0 * 1.45, elbow), 8, marks)


def short(a, kit, knee=50, r0=20, r1=20, seed=1, stripe=None):
    top = min(r0, 18)                           # keeps the round end inside the canvas
    poly = blob([(60 - r0, 26), (60 - r0 * .72, 24 - top * .72), (60, 24 - top), (60 + r0 * .72, 24 - top * .72), (60 + r0, 26),
                 (60 + r1 + 3, knee + 4, 1), (60, knee + 8), (60 - r1 - 3, knee + 4, 1)], .8, seed)
    marks = [([(0, knee - 6), (120, knee - 6), (120, knee + 1), (0, knee + 1)], stripe)] if stripe else []
    a.shape(poly, kit, (60 + r0 * .75, 30, r0 * 1.45, knee), 8, marks)


def boot(a, colors, sole=84, heel=36, toe=118, high=30, seed=1, trim="#ffffff", x=60):
    s = sole - 4.5
    poly = blob([(x - 19, s - high, 1), (x + 17, s - high - 2, 1), (x + 24, s - high * .62), (toe - 14, s - high * .52), (toe, s - 9),
                 (toe - 6, s, 1), (heel + 3, s, 1), (heel - 2, s - high * .5)], .8, seed)
    a.shape(poly, colors, (x + 34, s - high * .9, 62, high * .95), 8,
            [([(0, s - 7), (170, s - 7), (170, s + 9), (0, s + 9)], trim)])
    a.ink([(x + 24, s - high * .62), (x + 17, s - high * .34)], 4.5, closed=False)
    a.ink([(x + 35, s - high * .56), (x + 29, s - high * .30)], 4.5, closed=False)


def torso(a, body, kit, pants, lit, pants_poly, marks=(), collar=None, seed=1):
    a.shape(blob(pants_poly, .8, seed + 5), pants, (lit[0], lit[1] + 40, lit[2], lit[3]), 8)
    a.shape(blob(body, 1.0, seed), kit, lit, 8, marks)
    if collar:
        a.shape(blob(collar[0], .5, seed), collar[1], None, 6)


def band(y0, y1, dy=0):
    """A stripe across everything, bowed by nothing, tilted by dy."""
    return [(0, y0 - dy), (240, y0 + dy), (240, y1 + dy), (0, y1 - dy)]
