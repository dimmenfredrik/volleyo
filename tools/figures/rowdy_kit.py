"""Drawing helpers for the Rowdies look. Every shape is a list of points, so shading, stripes, lids and
teeth are cut with plain geometry and the SVG needs no masks or clip paths."""
import math
import random

NAVY = "#1b1a40"
LIGHT = (0.5, -0.866)     # the light comes from the upper front
DARK = (-0.55, 0.835)     # so the shadow sits low at the back


# ---------------------------------------------------------------- colour
def rgb(c):
    return [int(c[i:i + 2], 16) for i in (1, 3, 5)]


def mix(a, b, t):
    return "#%02x%02x%02x" % tuple(round(x + (y - x) * t) for x, y in zip(rgb(a), rgb(b)))


def lite(c, t=.3):
    return mix(c, "#fffbe0", t)


def deep(c, t=.35):
    return mix(c, "#3a0f58", t)


# ---------------------------------------------------------------- geometry
def spline(pts, closed=True, n=9):
    """Catmull-Rom through the points. A third value of 1 marks a sharp corner."""
    count = len(pts)
    out = []
    corner = [len(p) > 2 and p[2] for p in pts]
    for i in range(count if closed else count - 1):
        p1, p2 = pts[i], pts[(i + 1) % count]
        p0 = pts[i - 1] if (closed or i > 0) else p1
        p3 = pts[(i + 2) % count] if (closed or i + 2 < count) else p2
        if corner[i]:
            p0 = p1
        if corner[(i + 1) % count]:
            p3 = p2
        # centripetal-like tangents keep uneven spacing smooth
        d1 = math.dist(p0[:2], p1[:2]) or 1e-6
        d2 = math.dist(p1[:2], p2[:2]) or 1e-6
        d3 = math.dist(p2[:2], p3[:2]) or 1e-6
        t1, t2 = [], []
        for k in (0, 1):
            if p0 is p1:
                t1.append((p2[k] - p1[k]))
            else:
                t1.append(((p1[k] - p0[k]) / d1 * d2 + (p2[k] - p1[k]) / d2 * d1) / (d1 + d2) * d2)
            if p3 is p2:
                t2.append((p2[k] - p1[k]))
            else:
                t2.append(((p2[k] - p1[k]) / d2 * d3 + (p3[k] - p2[k]) / d3 * d2) / (d2 + d3) * d2)
        for s in range(n):
            t = s / n
            h1, h2 = 2 * t ** 3 - 3 * t ** 2 + 1, t ** 3 - 2 * t ** 2 + t
            h3, h4 = -2 * t ** 3 + 3 * t ** 2, t ** 3 - t ** 2
            out.append(tuple(h1 * p1[k] + h2 * t1[k] + h3 * p2[k] + h4 * t2[k] for k in (0, 1)))
    if not closed:
        out.append(tuple(pts[-1][:2]))
    return out


def oval(cx, cy, rx, ry, rot=0, n=56, fat=1.0):
    """An ellipse. fat below 1 gives a rounder-cornered box shape."""
    out = []
    a = math.radians(rot)
    for i in range(n):
        t = math.tau * i / n
        c, s = math.cos(t), math.sin(t)
        x = rx * math.copysign(abs(c) ** fat, c)
        y = ry * math.copysign(abs(s) ** fat, s)
        out.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
    return out


def turn(pts, deg, about):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return [(about[0] + (p[0] - about[0]) * c - (p[1] - about[1]) * s,
             about[1] + (p[0] - about[0]) * s + (p[1] - about[1]) * c) + tuple(p[2:]) for p in pts]


def move(pts, dx, dy, k=1.0, about=(0, 0)):
    return [(about[0] + (p[0] - about[0]) * k + dx, about[1] + (p[1] - about[1]) * k + dy) + tuple(p[2:]) for p in pts]


def area(poly):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(poly, poly[1:] + poly[:1])) / 2


def normals(poly):
    """Outward normals, softened over the neighbours."""
    s = 1 if area(poly) > 0 else -1
    n = len(poly)
    out = []
    for i in range(n):
        a, b = poly[(i - 2) % n], poly[(i + 2) % n]
        dx, dy = b[0] - a[0], b[1] - a[1]
        d = math.hypot(dx, dy) or 1
        out.append((s * dy / d, -s * dx / d))
    return out


def tube(spine, widths, n=10, cap0=True, cap1=True, roof=99):
    """A rubber hose. Returns (polygon, outline that leaves the far end open). roof limits how far the first cap bulges."""
    mid = spline(spine, False, n)
    m = len(mid)
    left, right = [], []
    for i, p in enumerate(mid):
        a, b = mid[max(0, i - 1)], mid[min(m - 1, i + 1)]
        d = math.dist(a, b) or 1
        nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        f = i / (m - 1) * (len(widths) - 1)
        j = min(int(f), len(widths) - 2)
        u = f - j
        u = u * u * (3 - 2 * u)
        w = (widths[j] * (1 - u) + widths[j + 1] * u) / 2
        left.append((p[0] + nx * w, p[1] + ny * w))
        right.append((p[0] - nx * w, p[1] - ny * w))

    def cap(a, b, flag, most=99):
        if not flag:
            return []
        cx, cy = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        r, t = math.dist(a, b) / 2, math.atan2(a[1] - cy, a[0] - cx)
        q = min(r, most)
        ax, ay = math.cos(t), math.sin(t)
        return [(cx + ax * r * math.cos(v) + ay * q * math.sin(v), cy + ay * r * math.cos(v) - ax * q * math.sin(v))
                for v in (math.pi * k / 10 for k in range(1, 10))]
    end = cap(left[-1], right[-1], cap1)
    start = cap(right[0], left[0], cap0, roof)
    poly = left + end + right[::-1] + start
    open_line = right[::-1] + start + left
    return poly, open_line


def band(poly, lo=None, hi=None, curve=None, tilt=0.0):
    """The part of poly between lo and hi, measured as y - curve(x) - tilt * x."""
    f = lambda p: p[1] - (curve(p[0]) if curve else 0) - tilt * p[0]

    def cut(ps, level, keep_above):
        out = []
        for a, b in zip(ps, ps[1:] + ps[:1]):
            da, db = f(a) - level, f(b) - level
            if not keep_above:
                da, db = -da, -db
            if da >= 0:
                out.append(a)
            if da * db < 0:
                u, v = 0.0, 1.0
                for _ in range(14):
                    w = (u + v) / 2
                    q = (a[0] + (b[0] - a[0]) * w, a[1] + (b[1] - a[1]) * w)
                    dq = (f(q) - level) * (1 if keep_above else -1)
                    if dq * da > 0:
                        u = w
                    else:
                        v = w
                out.append((a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u))
        return refine(out)

    def refine(ps):
        """Long cut edges must follow the curve."""
        if not curve or len(ps) < 3:
            return ps
        out = []
        for a, b in zip(ps, ps[1:] + ps[:1]):
            out.append(a)
            d = math.dist(a, b)
            if d > 9 and abs(f(a) - f(b)) < .6:
                n = int(d / 5)
                for k in range(1, n):
                    x = a[0] + (b[0] - a[0]) * k / n
                    out.append((x, curve(x) + tilt * x + f(a)))
        return out
    if lo is not None:
        poly = cut(poly, lo, True)
    if hi is not None and poly:
        poly = cut(poly, hi, False)
    return poly


def bow(cx, half, rise):
    """A curve for band(): 0 at cx +- half and rise at cx (negative lifts the middle)."""
    return lambda x: rise * (1 - min(1.5, abs(x - cx) / half) ** 2)


class Shag(list):
    """A furry outline. solid() shades it with a smaller copy of itself, so the shadow has tufts too."""


def fur(poly, size=13, step=20, lean=.5, seed=3, skip=None, sharp=False):
    """Turns an outline into soft locks: sharp valleys, round leaning tips. skip(x, y) leaves that stretch smooth."""
    rnd = random.Random(seed)
    nor = normals(poly)
    s = 1 if area(poly) > 0 else -1
    n = len(poly)
    marks, run, goal = [0], 0.0, step * 1.7
    for i in range(1, n):
        run += math.dist(poly[i], poly[i - 1])
        if run >= goal and n - i > 2:
            marks.append(i)
            run, goal = 0.0, step * 1.7 * rnd.uniform(.8, 1.25)
    pts = []
    for a, b in zip(marks, marks[1:] + [n]):
        mid = (a + b) // 2
        if skip and (skip(*poly[mid]) or skip(*poly[a])):
            pts += [poly[i] for i in range(a, b, 2)]
            continue
        fall = 1 if nor[mid][0] * s > 0 else -1      # locks point down on both flanks
        if abs(nor[mid][0]) < .35:
            fall = 1 if poly[mid][0] > sum(p[0] for p in poly) / n else -1
            fall *= 1 if nor[mid][1] < 0 else -1
            fall *= s
        h = size * rnd.uniform(.85, 1.2)
        wide = math.dist(poly[a], poly[b % n]) or 1

        def at(u, k):
            i = min(n - 1, int(a + (b - a) * u))
            (x, y), (nx, ny) = poly[i], nor[i]
            return x + nx * h * k, y + ny * h * k
        ux, uy = (poly[b % n][0] - poly[a][0]) / wide, (poly[b % n][1] - poly[a][1]) / wide
        x, y = at(.5 + .3 * fall, 1.0)
        push = h * lean * .7 * fall
        tip = (x + ux * push, y + uy * push) + ((1,) if sharp else ())
        root = (poly[a][0] - nor[a][0] * size * .15, poly[a][1] - nor[a][1] * size * .15, 1)
        belly = at(.5 - .18 * fall, .72)
        pts += [root, belly, tip] if fall > 0 else [root, tip, belly]
    return Shag(spline(pts, True, 6))


def clip(poly, hull):
    """poly cut by a convex outline."""
    s = 1 if area(hull) > 0 else -1
    for a, b in zip(hull, hull[1:] + hull[:1]):
        side = lambda p: s * ((b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]))
        out = []
        for p, q in zip(poly, poly[1:] + poly[:1]):
            u, v = side(p), side(q)
            if u >= 0:
                out.append(p)
            if u * v < 0:
                t = u / (u - v)
                out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
        poly = out
        if not poly:
            return []
    return poly


# ---------------------------------------------------------------- canvas
def d(poly, closed=True):
    return "M" + "L".join("%.1f %.1f" % (p[0], p[1]) for p in poly) + ("Z" if closed else "")


class Art:
    def __init__(self, w, h, ink=NAVY, line=8.5):
        self.w, self.h, self.ink, self.lw = w, h, ink, line
        self.body, self.defs = [], []
        self.out = 0.0

    def reach(self, pts, pad):
        """Remembers how far ink runs past the canvas."""
        for p in pts:
            self.out = max(self.out, pad - p[0], pad - p[1], p[0] + pad - self.w, p[1] + pad - self.h)

    def fill(self, poly, color, a=1.0):
        if poly and len(poly) > 2:
            self.body.append('<path d="%s" fill="%s"%s/>' % (d(poly), color, "" if a >= 1 else ' fill-opacity="%.2f"' % a))

    def line(self, pts, w=None, color=None, closed=False, a=1.0):
        self.reach(pts, (w or self.lw) / 2)
        self.body.append('<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round"%s/>'
                         % (d(pts, closed), color or self.ink, w or self.lw, "" if a >= 1 else ' stroke-opacity="%.2f"' % a))

    def curve(self, pts, w=None, color=None, a=1.0):
        self.line(spline(pts, False), w, color, False, a)

    def grad(self, poly, top, low):
        ys = [p[1] for p in poly]
        xs = [p[0] for p in poly]
        g = "g%d" % len(self.defs)
        self.defs.append('<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="%.0f" y1="%.0f" x2="%.0f" y2="%.0f"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>'
                         % (g, max(xs) * .6 + min(xs) * .4, min(ys), max(xs) * .4 + min(xs) * .6, max(ys), top, low))
        self.body.append('<path d="%s" fill="url(#%s)"/>' % (d(poly), g))

    def edge(self, poly, way, inset, depth, color, a, limit=0.0):
        """A tapering band along the side of poly that faces way."""
        nor = normals(poly)
        n = len(poly)
        amount = [max(0.0, (x * way[0] + y * way[1] - limit) / (1 - limit)) for x, y in nor]
        for _ in range(3):
            amount = [(amount[i - 1] + 2 * amount[i] + amount[(i + 1) % n]) / 4 for i in range(n)]
        live = [v > .02 for v in amount]
        if not any(live):
            return
        start = 0
        if all(live):
            runs = [list(range(n))]
        else:
            start = next(i for i in range(n) if not live[i])
            runs, now = [], []
            for k in range(1, n + 1):
                i = (start + k) % n
                if live[i]:
                    now.append(i)
                elif now:
                    runs.append(now)
                    now = []
            if now:
                runs.append(now)
        for r in runs:
            if len(r) < 4:
                continue
            out = [(poly[i][0] - nor[i][0] * inset, poly[i][1] - nor[i][1] * inset) for i in r]
            back = [(poly[i][0] - nor[i][0] * (inset + depth * math.sqrt(amount[i])),
                     poly[i][1] - nor[i][1] * (inset + depth * math.sqrt(amount[i]))) for i in reversed(r)]
            self.fill(out + back, color, a)

    def tone(self, poly, shade=14, gloss=5, rim=3, color=None, a=.30, white=.62, rimcolor="#ffffff"):
        w = self.lw / 2
        if shade:
            self.edge(poly, DARK, 0, shade + w, color or "#3b0b63", a)
        if rim:
            self.edge(poly, (-.95, .1), w + .5, rim, rimcolor, .5, .55)
        if gloss:
            self.edge(poly, LIGHT, w + gloss * .9, gloss, "#ffffff", white, .72)

    def solid(self, poly, color, shade=14, gloss=5, rim=3, w=None, ink=None, paint=None, outline=None, sh=None, a=.30, low=None, white=.62, top=None, limb=False):
        """Fill, pattern, two-tone shadow, rim, gloss, then ink."""
        if isinstance(poly, Shag):
            xs, ys = [p[0] for p in poly], [p[1] for p in poly]
            cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
            hx, hy = (max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2
            self.fill(poly, mix(color, sh or "#3b0b63", a))
            kx, ky = 1 - .62 * shade / hx, 1 - .8 * shade / hy
            lit = [(cx + (p[0] - cx) * kx + .38 * shade, cy + (p[1] - cy) * ky - .5 * shade) for p in poly]
            self.grad(lit, lite(color, .25), color)
        elif limb:
            # flat colour and a side shadow, so two limb pieces meet without a ring
            self.fill(poly, color)
            if paint:
                paint(poly)
            w2 = self.lw / 2
            self.edge(poly, (-1, 0), 0, shade + w2, sh or "#3b0b63", a, .25)
            self.edge(poly, (1, 0), w2 + 2.5, gloss, "#ffffff", white * .7, .75)
        else:
            self.grad(poly, top or lite(color, .22), low or mix(color, deep(color), .16))
            if paint:
                paint(poly)
            self.tone(poly, shade, gloss, rim, sh, a, white)
        if w != 0:
            if outline is None:
                self.line(poly, w, ink, True)
            else:
                self.line(outline, w, ink)

    def merge(self, shapes, w=None):
        """Ink round several shapes as if they were one. shapes is [(poly, colour), ...]."""
        for poly, _ in shapes:
            self.line(poly, (w or self.lw) * 2, None, True)
        for poly, color in shapes:
            self.fill(poly, color)

    def shine(self, x, y, rx, ry, rot=-30, a=.8):
        self.fill(oval(x, y, rx, ry, rot, 24), "#ffffff", a)

    # ------------------------------------------------------------ eyes
    def eye(self, x, y, rx, ry, look=(.3, .1), pr=.42, lid=None, lidcolor="#888888", tilt=0.0, low=None, iris=None,
            white="#ffffff", rot=0, pupil=1.0, w=None):
        """lid and low are how far each lid has come, 0..1 of the eye's height. tilt leans the upper lid."""
        ball = oval(x, y, rx, ry, rot)
        self.fill(ball, white)
        self.edge(ball, (-.35, -.94), 0, ry * .34, "#5a55b8", .30)
        px, py = x + look[0] * rx, y + look[1] * ry
        r = pr * min(rx, ry)
        if iris:
            self.fill(oval(px, py, r * 1.5, r * 1.5 * 1.05), mix(iris, self.ink, .45))
            self.fill(oval(px, py, r * 1.3, r * 1.3 * 1.05), iris)
            self.fill(oval(px + r * .15, py + r * .6, r * .85, r * .5), lite(iris, .55), .8)
        self.fill(oval(px, py, r * pupil, r * 1.08), self.ink)
        self.fill(oval(px + r * .38, py - r * .42, r * .36, r * .38), "#ffffff")
        self.fill(oval(px - r * .4, py + r * .42, r * .16, r * .17), "#ffffff", .85)
        if low:
            c = bow(x, rx, -ry * .16)
            self.fill(band(ball, y + ry - 2 * ry * low, None, c), mix(lidcolor, "#ffffff", .08))
            part = [p for p in band(ball, y + ry - 2 * ry * low, None, c) if abs(p[1] - c(p[0]) - (y + ry - 2 * ry * low)) < 1]
            part.sort()
            if len(part) > 1:
                self.line(part, self.lw * .62)
        if lid:
            lv = y - ry + 2 * ry * lid - tilt * x
            cap = band(ball, None, lv, None, tilt)
            self.fill(cap, lidcolor)
            self.edge(cap, (.3, -.95), self.lw * .5, ry * .13, "#ffffff", .3, .3) if lid > .25 else None
            part = [p for p in cap if abs(p[1] - tilt * p[0] - lv) < 1]
            part.sort()
            if len(part) > 1:
                self.line([part[0], part[-1]], self.lw * .95)
        self.line(ball, w, None, True)

    def shut(self, x, y, rx, ry, color, happy=False, rot=0, lash=False):
        """A closed eye: the whole ball under its lid."""
        ball = oval(x, y, rx, ry, rot)
        self.solid(ball, color, ry * .3, 4, 0)
        k = -1 if happy else 1
        yy = y + ry * (.28 if not happy else .3)
        arc = [(x - rx * .84, yy - k * ry * .16), (x - rx * .4, yy + k * ry * .1), (x + rx * .1, yy + k * ry * .16), (x + rx * .84, yy - k * ry * .16)]
        self.curve(arc, self.lw * 1.15)
        if lash:
            for u in (-.55, 0, .55):
                self.curve([(x + rx * u, yy + ry * .12), (x + rx * (u * 1.25 + .04), yy + ry * .36)], self.lw * .7)

    def squeeze(self, x, y, rx, ry, color, way=1, rot=0):
        """Pain: the eye pinched to > or <."""
        ball = oval(x, y, rx, ry, rot)
        self.solid(ball, color, ry * .3, 4, 0)
        self.curve([(x - way * rx * .55, y - ry * .42), (x + way * rx * .42, y + ry * .04, 1), (x - way * rx * .55, y + ry * .46)], self.lw * 1.2)

    def spiral(self, x, y, rx, ry, color="#ffffff", turns=2.4, way=1, line=None):
        ball = oval(x, y, rx, ry)
        self.fill(ball, color)
        self.edge(ball, (-.35, -.94), 0, ry * .3, "#5a55b8", .30)
        pts = []
        for i in range(60):
            t = i / 59
            a = way * t * turns * math.tau
            pts.append((x + math.cos(a) * rx * .74 * t, y + math.sin(a) * ry * .74 * t))
        self.line(pts, self.lw * .8, line)
        self.line(ball, None, None, True)

    # ------------------------------------------------------------ mouths
    def mouth(self, poly, top=None, low=None, tongue=None, gaps_top=(), gaps_low=(), inside="#5c0f33", tonguecolor="#ff6f86",
              teeth="#fffdf0", w=None):
        """top, low, tongue are (level, curve) pairs for band(). gaps are x positions between teeth."""
        self.fill(poly, inside)
        self.edge(poly, (0, -1), 0, 16, "#22051f", .55)
        if tongue:
            t = band(poly, tongue[0], None, tongue[1])
            self.fill(t, tonguecolor)
            self.edge(t, (.3, -.95), self.lw * .2, 5, "#ffffff", .45, .5)
        for spec, gaps, up in ((top, gaps_top, True), (low, gaps_low, False)):
            if not spec:
                continue
            t = band(poly, None, spec[0], spec[1]) if up else band(poly, spec[0], None, spec[1])
            if len(t) < 3:
                continue
            self.fill(t, teeth)
            self.edge(t, DARK, 0, 5, "#6a4a9a", .25)
            edge = sorted(p for p in t if abs(p[1] - (spec[1](p[0]) if spec[1] else 0) - spec[0]) < .8)
            if len(edge) > 1:
                self.line(edge, self.lw * .5)
            for g in gaps:
                ys = [p[1] for p in t if abs(p[0] - g) < 9]
                if len(ys) > 1 and max(ys) - min(ys) > 6:
                    self.line([(g, min(ys)), (g + (1 if up else -1), max(ys))], self.lw * .42)
        self.line(poly, w, None, True)

    def grit(self, poly, mid, gaps, teeth="#fffdf0", w=None):
        """Clenched teeth: one row of teeth split by the line mid(x)."""
        self.fill(poly, teeth)
        self.edge(poly, DARK, 0, 9, "#6a4a9a", .28)
        ys = lambda x: [p[1] for p in poly if abs(p[0] - x) < 8]
        for g in gaps:
            v = ys(g)
            if len(v) > 1:
                self.line([(g - 1, min(v)), (g, mid(g)), (g + 1, max(v))], self.lw * .48)
        xs = [p[0] for p in poly]
        a, b = min(xs) + 2, max(xs) - 2
        self.line([(a + (b - a) * k / 24, mid(a + (b - a) * k / 24)) for k in range(25)], self.lw * .62)
        self.line(poly, w, None, True)

    def spike(self, x, y, w, h, color="#fffdf0", lean=0.0, ink=None):
        """One tooth or tusk: base centre x,y. Positive h points up."""
        p = spline([(x - w / 2, y, 1), (x - w * .42 + lean * .4, y - h * .55), (x + lean, y - h, 1), (x + w * .5 + lean * .4, y - h * .5), (x + w / 2, y, 1)], True, 7)
        self.solid(p, color, 4, 2, 0, ink or self.lw * .8)

    def stars(self, spots):
        for x, y, r in spots:
            p = []
            for i in range(10):
                a = math.radians(-90 + i * 36 + x)
                q = r if i % 2 == 0 else r * .48
                p.append((x + q * math.cos(a), y + q * math.sin(a)))
            self.line(p, self.lw * 1.25, None, True)
            self.fill(p, "#ffe23d")

    def save(self, path):
        if self.out > .3:
            print("  ink past the edge by %.1f: %s" % (self.out, path.replace("\\", "/").split("/")[-1]))
        defs = "<defs>%s</defs>" % "".join(self.defs) if self.defs else ""
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s\n%s\n</svg>\n'
                    % (self.w, self.h, self.w, self.h, defs, "\n".join(self.body)))
