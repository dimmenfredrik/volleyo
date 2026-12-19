"""Drawing helpers for the "Brawlers" look: smooth shapes, brush ink, cel shading.

A shape is a list of points. (x, y) is a smooth point, (x, y, 1) is a corner.
Light comes from the upper right, so ink is heavier and shadows sit lower left.
"""
import math
from contextlib import contextmanager

INK = "#15101d"


def _unit(x, y):
    n = math.hypot(x, y) or 1e-6
    return x / n, y / n


def _n(v):
    s = f"{v:.1f}"
    return s[:-2] if s.endswith(".0") else s


def _segs(p, closed=True):
    """Cubic bezier segments through the points."""
    n = len(p)
    hin, hout = [], []
    for i in range(n):
        x, y = p[i][:2]
        a = p[i - 1] if closed or i else p[i]
        b = p[(i + 1) % n] if closed or i < n - 1 else p[i]
        la = math.hypot(x - a[0], y - a[1])
        lb = math.hypot(b[0] - x, b[1] - y)
        if len(p[i]) > 2 or la < 1e-6 or lb < 1e-6:
            hin.append((x + (a[0] - x) * .3, y + (a[1] - y) * .3))
            hout.append((x + (b[0] - x) * .3, y + (b[1] - y) * .3))
            continue
        ua, ub = _unit(x - a[0], y - a[1]), _unit(b[0] - x, b[1] - y)
        tx, ty = _unit(ua[0] * lb + ub[0] * la, ua[1] * lb + ub[1] * la)
        hin.append((x - tx * la * .36, y - ty * la * .36))
        hout.append((x + tx * lb * .36, y + ty * lb * .36))
    for i in range(n if closed else n - 1):
        j = (i + 1) % n
        yield p[i][:2], hout[i], hin[j], p[j][:2]


def path(p, closed=True):
    out = []
    for a, b, c, d in _segs(p, closed):
        if not out:
            out.append(f"M{_n(a[0])} {_n(a[1])}")
        out.append("C" + " ".join(f"{_n(q[0])} {_n(q[1])}" for q in (b, c, d)))
    return "".join(out) + ("Z" if closed else "")


def sample(p, closed=True, step=4.0):
    """Evenly spaced points along the curve."""
    raw = []
    for a, b, c, d in _segs(p, closed):
        for k in range(16):
            t = k / 16
            u = 1 - t
            raw.append(tuple(u**3 * a[i] + 3 * u * u * t * b[i] + 3 * u * t * t * c[i] + t**3 * d[i] for i in (0, 1)))
    raw.append(p[0][:2] if closed else p[-1][:2])
    total = sum(math.dist(raw[i], raw[i + 1]) for i in range(len(raw) - 1))
    n = max(3, round(total / step))
    out, want, gone = [raw[0]], total / n, 0.0
    for i in range(len(raw) - 1):
        d = math.dist(raw[i], raw[i + 1])
        while d and gone + d >= want * len(out) and len(out) < n:
            t = (want * len(out) - gone) / d
            out.append((raw[i][0] + (raw[i + 1][0] - raw[i][0]) * t, raw[i][1] + (raw[i + 1][1] - raw[i][1]) * t))
        gone += d
    if not closed:
        out.append(raw[-1])
    return out


def move(p, dx=0, dy=0):
    return [(q[0] + dx, q[1] + dy, *q[2:]) for q in p]


def turn(p, deg, cx, cy, kx=1.0, ky=None):
    ky = kx if ky is None else ky
    a = math.radians(deg)
    out = []
    for q in p:
        x, y = (q[0] - cx) * kx, (q[1] - cy) * ky
        out.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a), *q[2:]))
    return out


def oval(cx, cy, rx, ry=None, deg=0):
    ry = rx if ry is None else ry
    p = [(cx + rx * math.cos(k * math.pi / 5), cy + ry * math.sin(k * math.pi / 5)) for k in range(10)]
    return turn(p, deg, cx, cy) if deg else p


def fur(p, step=22, amp=9, lean=.35):
    """Uneven, slightly curved tufts round a closed shape. Points run clockwise on screen, lean tips the tufts that way."""
    s = sample(p, True, 2.0)
    n, out, i, k = len(s), [], 0, 0
    while i < n - 4:
        size = (1.15, .7, 1.0, .55, 1.3, .8)[k % 6]
        w = max(4, round(step * (.55 + .45 * size) / 2))
        if n - i - w < w * .6:
            w = n - i
        a, b = s[i], s[(i + w) % n]
        tx, ty = _unit(b[0] - a[0], b[1] - a[1])
        nx, ny, d, h = ty, -tx, math.dist(a, b), amp * size * 1.35
        out.append((*a, 1))
        out.append((a[0] + tx * d * .42 + nx * h * .62, a[1] + ty * d * .42 + ny * h * .62))
        out.append((a[0] + tx * d * (.75 + lean) + nx * h, a[1] + ty * d * (.75 + lean) + ny * h, 1))
        i, k = i + w, k + 1
    return out


class Art:
    def __init__(self, w, h):
        self.w, self.h, self.o, self.defs, self.ids = w, h, [], [], 0
        self.swell = 1.0  # multiplies every outline

    def shrink(self, k, x, y):
        """Scale the whole drawing about (x, y)."""
        self.o = [f'<g transform="translate({x * (1 - k):.2f} {y * (1 - k):.2f}) scale({k})">', *self.o, "</g>"]
        return self

    def svg(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
                f'viewBox="0 0 {self.w} {self.h}"><defs>{"".join(self.defs)}</defs>\n' + "\n".join(self.o) + "\n</svg>\n")

    def fill(self, p, color, op=1.0):
        self.o.append(f'<path d="{path(p)}" fill="{color}"' + (f' fill-opacity="{op}"' if op < 1 else "") + "/>")

    def line(self, p, color=INK, w=4.0, closed=False):
        self.o.append(f'<path d="{path(p, closed)}" fill="none" stroke="{color}" stroke-width="{w}" '
                      'stroke-linecap="round" stroke-linejoin="round"/>')

    def ink(self, p, w=5.0, heavy=3.0):
        """A silhouette in ink, swelling on the lower left."""
        w, heavy = w * self.swell, heavy * self.swell
        d, s = path(p), f'fill="{INK}" stroke="{INK}" stroke-linejoin="round"'
        self.o.append(f'<path d="{d}" {s} stroke-width="{w * 2}"/>')
        if heavy:
            self.o.append(f'<path d="{d}" {s} stroke-width="{w * 2}" transform="translate({-heavy * .8:.1f} {heavy:.1f})"/>')

    @contextmanager
    def clip(self, p):
        self.ids += 1
        self.defs.append(f'<clipPath id="c{self.ids}"><path d="{path(p)}"/></clipPath>')
        self.o.append(f'<g clip-path="url(#c{self.ids})">')
        yield
        self.o.append("</g>")

    def cast(self, p, dx, dy, color, op=1.0):
        """Everything outside the shape when it is moved by (dx, dy). Use it inside clip(p)."""
        self.o.append(f'<path fill-rule="evenodd" d="M-200 -200H800V800H-200Z{path(move(p, dx, dy))}" fill="{color}"'
                      + (f' fill-opacity="{op}"' if op < 1 else "") + "/>")

    def solid(self, p, base, shade=None, off=(13, -9), w=5.0, heavy=3.0, inner=None, light=None, rim=(-7, 6), op=1.0):
        """Ink, flat colour, details, hard shadow and a lit edge.
        op < 1 is for printed cloth: the shadow goes under the print, which is then darkened in its own colour."""
        if w:
            self.ink(p, w, heavy)
        with self.clip(p):
            self.fill(p, base)
            if light:
                self.cast(p, *rim, light)
            if shade and op < 1:
                self.cast(p, *off, shade)
            if inner:
                inner()
            if shade:
                self.cast(p, *off, *((shade, 1) if op == 1 else ("#230c4a", .22)))

    def brush(self, p, w=6.0, color=INK, a=.12, b=.0, peak=.5):
        """A tapered brush stroke. a and b are the widths of the ends, peak is where it is widest."""
        s = sample(p, False, max(3.0, w * .8))
        n = len(s)
        left, right = [], []
        for i, (x, y) in enumerate(s):
            t = i / (n - 1)
            k = t / peak if t < peak else (1 - t) / (1 - peak)
            end = a if t < peak else b
            h = w / 2 * (end + (1 - end) * math.sin(k * math.pi / 2) ** .8)
            q, r = s[max(0, i - 1)], s[min(n - 1, i + 1)]
            tx, ty = _unit(r[0] - q[0], r[1] - q[1])
            left.append((x + ty * h, y - tx * h))
            right.append((x - ty * h, y + tx * h))
        self.fill([(*left[0], 1), *left[1:-1], (*left[-1], 1), (*right[-1], 1), *right[-2:0:-1], (*right[0], 1)], color)

    def hatch(self, x, y, n=4, gap=(7, 4), along=(14, -14), w=3.6, color=INK):
        """Parallel tapered strokes for the shadows."""
        for i in range(n):
            k = 1 - .16 * abs(i - (n - 1) / 2)
            ax, ay = x + gap[0] * i, y + gap[1] * i
            self.brush([(ax, ay), (ax + along[0] * k * .5 + 1, ay + along[1] * k * .5 + 1), (ax + along[0] * k, ay + along[1] * k)], w, color, .5, 0, .2)

    # ---- faces ----
    def eye(self, x, y, rx, ry, lid=None, skin="#fff", look=(.3, .05), pupil=.36, white="#fffdf4", iris=None, low=None,
            w=4.0, deg=0, slot=False, lidw=8.0, shape=None):
        """An open eye. lid=(left, right): height of the upper lid at each side, -1 top to 1 bottom."""
        e = shape or oval(x, y, rx, ry, deg)
        self.ink(e, w, 1.5)
        with self.clip(e):
            self.fill(e, white)
            self.cast(e, rx * .18, ry * .3, "#b9b4d6")
            px, py, r = x + look[0] * rx, y + look[1] * ry, pupil * min(rx, ry) * 1.15
            if iris:
                self.fill(oval(px, py, r * 1.9), INK)
                self.fill(oval(px, py, r * 1.6), iris)
            if slot:
                self.fill([(px - r * 1.6, py - r * .6), (px, py - r * .75), (px + r * 1.6, py - r * .6), (px + r * 1.6, py + r * .6), (px, py + r * .75), (px - r * 1.6, py + r * .6)], INK)
            else:
                self.fill(oval(px, py, r, r * 1.1), INK)
            self.fill(oval(px + r * .4, py - r * .45, r * .34), "#ffffff")
            for k, side in ((lid, -1), (low, 1)):
                if k:
                    a, b = (x - rx * 1.3, y + ry * k[0]), (x + rx * 1.3, y + ry * k[1])
                    far = y + side * ry * 2
                    mid = (x, (a[1] + b[1]) / 2 + side * ry * .12)
                    self.fill([(*a, 1), mid, (*b, 1), (b[0], far, 1), (a[0], far, 1)], skin)
                    self.line([a, mid, b], INK, lidw if side < 0 else lidw * .6)

    def shut(self, x, y, rx, ry, skin, shade=None, sag=.45, tilt=0.0, w=8.0):
        """A closed eye: the lid over the ball and a heavy lash line."""
        e = oval(x, y, rx, ry)
        self.solid(e, skin, shade, (rx * .25, -ry * .3), 3.5, 1)
        self.brush([(x - rx * 1.1, y + ry * (.1 - tilt)), (x - rx * .4, y + ry * (sag + .08 - tilt * .4)), (x + rx * .4, y + ry * (sag + .08 + tilt * .4)), (x + rx * 1.12, y + ry * (.1 + tilt))], w * 1.15, INK, .5, .5)

    def squeeze(self, x, y, r, side=1, w=11.0):
        """An eye pressed shut like > (side 1) or < (side -1)."""
        self.brush([(x - r * side, y - r * .75), (x - r * .1 * side, y - r * .42), (x + r * .9 * side, y + r * .05)], w, INK, .35, .5, .7)
        self.brush([(x + r * .9 * side, y), (x - r * .1 * side, y + r * .32), (x - r * .9 * side, y + r * .78)], w * .9, INK, .5, .1, .35)

    def joy(self, x, y, rx, ry, w=12.0):
        """A happy closed eye."""
        self.brush([(x - rx, y + ry * .5), (x - rx * .5, y - ry * .4), (x + rx * .1, y - ry * .55), (x + rx * .65, y - ry * .2), (x + rx, y + ry * .55)], w, INK, .3, .3)

    def spiral(self, x, y, rx, ry, white="#fffdf4", w=4.0):
        e = oval(x, y, rx, ry)
        self.ink(e, w, 1.5)
        self.fill(e, white)
        p = []
        for i in range(17):
            a, k = i * .72, .06 + i / 16 * .74
            p.append((x + rx * k * math.cos(a), y + ry * k * math.sin(a)))
        self.line(p, INK, max(4.0, rx * .15))

    def mouth(self, p, teeth=None, tongue=None, dark="#4a0f22", w=4.5, gap=None, gold=None, cols=6, low=None):
        """An open mouth. teeth/low: how much of the height the upper/lower row takes."""
        self.ink(p, w, 2)
        xs, ys = [q[0] for q in p], [q[1] for q in p]
        x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
        with self.clip(p):
            self.fill(p, dark)
            if tongue:
                self.solid(tongue, "#f0627a", "#b8335a", (6, -5), 3, 0)
            for row, side in ((teeth, 0), (low, 1)):
                if not row:
                    continue
                step = (x1 - x0) / cols
                s = sample([q for q in p], True, 3)
                for i in range(cols):
                    a, b = x0 + step * i, x0 + step * (i + 1)
                    if gap is not None and i == gap and side == 0:
                        continue
                    near = [q[1] for q in s if a - 4 <= q[0] <= b + 4] or [y0, y1]
                    edge = max(near) if side else min(near)
                    h = (y1 - y0) * row * (1 + .08 * math.sin(i * 2.1))
                    t = [(a + .5, edge - 12 + 24 * side, 1), (b - .5, edge - 12 + 24 * side, 1), (b - 1, edge + (h if not side else -h), 1), (a + 1, edge + (h if not side else -h), 1)]
                    self.fill(t, "#ffc93c" if gold == i and side == 0 else "#fff8e2")
                    self.line(t, INK, 3.2, True)

    def plaster(self, x, y, deg=-25, k=1.0):
        p = turn([(x - 26, y - 8), (x - 20, y - 10), (x + 20, y - 10), (x + 26, y - 8), (x + 26, y + 8), (x + 20, y + 10), (x - 20, y + 10), (x - 26, y + 8)], deg, x, y, k)

        def pad():
            self.fill(turn([(x - 9, y - 12, 1), (x + 9, y - 12, 1), (x + 9, y + 12, 1), (x - 9, y + 12, 1)], deg, x, y, k), "#f8dcb4")
            for dx in (-18, 18):
                for dy in (-4, 4):
                    self.fill(turn(oval(x + dx, y + dy, 1.9), deg, x, y, k), "#a8693f")
        self.solid(p, "#eeb886", "#c98658", (3, -4), 3.2, 1.2, pad)

    def scar(self, p, n=3, w=5.0, color=INK):
        self.brush(p, w, color, .1, .1)
        s = sample(p, False, 3)
        for i in range(n):
            j = int((i + 1) / (n + 1) * (len(s) - 1))
            (x, y), q, r = s[j], s[max(0, j - 1)], s[min(len(s) - 1, j + 1)]
            tx, ty = _unit(r[0] - q[0], r[1] - q[1])
            self.brush([(x - ty * 8, y + tx * 8), (x + ty * 8, y - tx * 8)], w * .75, color, .4, .2)

    def stars(self, spots, color="#ffe14a"):
        for x, y, r in spots:
            p = []
            for i in range(10):
                a, k = -math.pi / 2 + i * math.pi / 5 + .2, r if i % 2 == 0 else r * .45
                p.append((x + k * math.cos(a), y + k * math.sin(a), 1))
            self.ink(p, 3.4, 1)
            self.fill(p, color)
