"""Bodies and limbs of the Brawlers. Every character has its own build, hands and feet."""
import math

from brawl_ink import INK, Art as Canvas, fur, move, oval, turn



def Art(w, h):
    c = Canvas(w, h)
    c.swell = 1.1
    return c


YEL, YELS, YELL = "#ffcb1f", "#f39a1a", "#ffe67a"
NAVY, NAVYS, NAVYL = "#2b3a78", "#171e48", "#4a5fae"
RED, REDS, REDL = "#f5423f", "#c9213f", "#ff8272"
WHT, WHTS = "#fff8ec", "#cdc3e0"
MINT, MINTS, MINTL = "#62e6b8", "#2a9c8a", "#b4ffe2"
HOME = {"gull", "troll", "inky", "king", "bucket"}

RIG = {
    "gull": {"scale": 1.0, "neck": [130, 50], "shoulder_near": [74, 74], "shoulder_far": [172, 74], "hip_near": [100, 176], "hip_far": [140, 176],
             "elbow": [60, 88], "knee": [60, 96], "sole": 130, "back_at": [84, 168], "back_flap": .25},
    "troll": {"scale": 1.16, "neck": [134, 66], "shoulder_near": [46, 80], "shoulder_far": [198, 80], "hip_near": [86, 178], "hip_far": [156, 178],
              "elbow": [60, 92], "knee": [60, 70], "sole": 106},
    "inky": {"scale": .98, "neck": [122, 48], "shoulder_near": [82, 74], "shoulder_far": [160, 74], "hip_near": [98, 178], "hip_far": [144, 178],
             "elbow": [60, 92], "knee": [60, 78], "sole": 122, "back_at": [120, 172], "back_flap": .5},
    "king": {"scale": 1.0, "neck": [126, 56], "shoulder_near": [64, 78], "shoulder_far": [178, 78], "hip_near": [88, 182], "hip_far": [152, 182],
             "elbow": [60, 90], "knee": [60, 66], "sole": 106, "back_at": [112, 96], "back_flap": .35},
    "bucket": {"scale": 1.04, "neck": [122, 52], "shoulder_near": [58, 76], "shoulder_far": [184, 76], "hip_near": [90, 178], "hip_far": [150, 178],
               "elbow": [60, 88], "knee": [60, 74], "sole": 118},
    "skull": {"scale": 1.02, "neck": [122, 44], "shoulder_near": [82, 70], "shoulder_far": [160, 70], "hip_near": [102, 176], "hip_far": [140, 176],
              "elbow": [60, 96], "knee": [60, 100], "sole": 132},
    "hound": {"scale": 1.04, "neck": [122, 48], "shoulder_near": [68, 74], "shoulder_far": [174, 74], "hip_near": [100, 176], "hip_far": [142, 176],
              "elbow": [60, 92], "knee": [60, 98], "sole": 132, "back_at": [84, 170], "back_flap": .3},
    "moth": {"scale": .94, "neck": [120, 48], "shoulder_near": [88, 74], "shoulder_far": [154, 74], "hip_near": [104, 176], "hip_far": [138, 176],
             "elbow": [60, 92], "knee": [60, 90], "sole": 124, "back_at": [112, 96], "back_flap": 1.0},
    "chilli": {"scale": .98, "neck": [120, 48], "shoulder_near": [74, 74], "shoulder_far": [166, 74], "hip_near": [100, 176], "hip_far": [142, 176],
               "elbow": [60, 88], "knee": [60, 92], "sole": 130},
    "yeti": {"scale": 1.14, "neck": [128, 62], "shoulder_near": [46, 84], "shoulder_far": [196, 84], "hip_near": [88, 180], "hip_far": [156, 180],
             "elbow": [60, 88], "knee": [60, 68], "sole": 106},
}


# Standing height in canvas units and how far the head is shrunk about the neck.
HEIGHT = {"gull": 462, "troll": 494, "inky": 462, "king": 430, "bucket": 462, "skull": 478, "hound": 474, "moth": 440, "chilli": 452, "yeti": 490}
HEAD = {"gull": .80, "troll": .80, "inky": .74, "king": .82, "bucket": .74, "skull": .78, "hound": .79, "moth": .82, "chilli": .74, "yeti": .80}
_TOP = {"gull": 50, "troll": 5, "inky": 18, "king": 8, "bucket": 8, "skull": 20, "hound": 55, "moth": 24, "chilli": 2, "yeti": 24}
for _who, _r in RIG.items():
    _tall = _r["knee"][1] + _r["sole"] - 44 + 180 - _r["neck"][1] + (310 - _TOP[_who]) * HEAD[_who]
    _r["scale"] = round(HEIGHT[_who] / _tall, 3)


def kit(who):
    """shirt, shirt shade, shirt light, trim, trim shade, shorts, shorts shade"""
    return (YEL, YELS, YELL, NAVY, NAVYS, NAVY, NAVYS) if who in HOME else (RED, REDS, REDL, WHT, WHTS, WHT, WHTS)


def tube(x0, y0, r0, x1, y1, r1, rm=None, t=.45, lean=0):
    """A limb with round ends. rm is the half width of the muscle at t."""
    xm, ym = x0 + (x1 - x0) * t + lean, y0 + (y1 - y0) * t
    rm = (r0 + r1) / 2 if rm is None else rm
    r0y = min(r0, y0 - 9)
    return [(x0, y0 - r0y), (x0 + r0 * .72, y0 - r0y * .8), (x0 + r0, y0), (xm + rm, ym), (x1 + r1, y1), (x1, y1 + r1), (x1 - r1, y1), (xm - rm, ym), (x0 - r0, y0), (x0 - r0 * .72, y0 - r0y * .8)]


def limb(x0, y0, r0, x1, y1, r1):
    """A tapered capsule in any direction."""
    a, out = math.atan2(y1 - y0, x1 - x0), []
    for x, y, r, b in ((x1, y1, r1, a - math.pi / 2), (x0, y0, r0, a + math.pi / 2)):
        out += [(x + r * math.cos(b + k * math.pi / 4), y + r * math.sin(b + k * math.pi / 4)) for k in range(5)]
    return out


def web_foot(c, ax, a, s, reach, K, S, L, W):
    """A webbed foot seen from above and in front: ankle (ax, a), sole s."""
    web = [(ax - 12, a + 2), (ax + 12, a - 2), (reach - 6, s - 28), (reach - 14, s - 16), (reach - 28, s - 9), (ax + 46, s - 8), (ax + 28, s - 4), (ax - 8, s - 8), (ax - 18, s - 18)]
    c.solid(web, W, S, (4, -7), 5, 2.5)
    for x, y, r in ((reach - 11, s - 22, 9), (reach - 26, s - 13, 10), (ax + 34, s - 10, 11)):
        c.solid(limb(ax + 4, a + 10, 10, x, y, r), K, S, (3, -6), 4.5, 2, None, L, (-3, 4))
    c.solid(limb(ax, a + 2, 12, ax - 3, s - 15, 13), K, S, (6, -5), 4.5, 2)
    c.fill([(ax - 4, a), (ax + 14, a + 4), (ax + 22, a + 16), (ax + 10, s - 12), (ax - 2, a + 18)], K)


def bare_foot(c, s, K, S, L, nail, claw=False):
    """A big bare foot in profile, toes fanned towards the viewer."""
    for x, y, r in ((140, s - 18, 14), (125, s - 14, 13), (106, s - 11, 11)):
        c.solid(limb(x - 34, y - 3, r, x, y, r), K, S, (3, -7), 5, 2.5, None, L, (-4, 4))
        if claw:
            c.solid([(x + 2, y - 8, 1), (x + r + 2, y - 4), (x + r + 9, y + 9, 1), (x + 4, y + 3, 1)], nail, None, w=3, heavy=0)
        else:
            c.solid([(x, y - 8), (x + r * .7, y - 7), (x + r * .85, y + 1), (x + 1, y + 1)], nail, None, w=3, heavy=0)
    c.solid([(32, s - 38), (60, s - 48), (88, s - 42), (110, s - 32), (106, s - 14), (90, s - 1), (60, s), (30, s - 2), (22, s - 18)], K, S, (9, -10), 5.5, 2.5, None, L, (-5, 6))


def band(c, y, h, color, sag=5, x0=-20, x1=260):
    m = (x0 + x1) / 2
    c.fill([(x0, y - sag, 1), (m, y + sag), (x1, y - sag, 1), (x1, y + h - sag, 1), (m, y + h + sag), (x0, y + h - sag, 1)], color)


def crest(c, x, y, home, k=1.0):
    """Home: a star over waves. Away: two fangs under a flame."""
    at = lambda q: [(x + a[0] * k, y + a[1] * k, *a[2:]) for a in q]
    sh = at([(-17, -18, 1), (0, -22), (17, -18, 1), (17, 2), (0, 22, 1), (-17, 2)])
    c.ink(sh, 3.6, 1)
    if home:
        c.fill(sh, NAVY)
        c.fill(at([(0, -17, 1), (3, -9, 1), (11, -8, 1), (5, -3, 1), (7, 5, 1), (0, 0, 1), (-7, 5, 1), (-5, -3, 1), (-11, -8, 1), (-3, -9, 1)]), WHT)
        c.line(at([(-9, 8), (-4, 11), (0, 8), (4, 11), (9, 8)]), "#58c8f0", 3 * k)
    else:
        c.fill(sh, WHT)
        c.fill(at([(0, -19, 1), (8, -8), (5, -1), (-5, -1), (-8, -9), (-3, -9, 1)]), RED)
        for s in (-1, 1):
            c.fill(at([(1.5 * s, 2, 1), (11 * s, 1, 1), (4 * s, 15, 1)]), INK)


def shirt(who, p, neck, cx, cy, ck=1.15, hem=0, folds=(), hoops=None, seams=True):
    """The jersey. p is its outline, neck the collar centre, cx/cy the crest."""
    c = Art(240, 220)
    home = who in HOME
    K, S, L, T, TS, _, _ = kit(who)
    keeper = who in ("bucket", "yeti")

    def print_():
        for y, h, col in (hoops or ((148 + hem, 9, T), (162 + hem, 5, WHT if home else INK), (172 + hem, 9, T))):
            band(c, y, h, col)
        if keeper:
            band(c, 92, 44, INK, 7)
            band(c, 96, 36, MINT, 7)
        # shoulder yoke
        nx, ny = neck
        c.fill([(nx - 46, ny - 30, 1), (nx - 37, ny + 4), (nx, ny + 24), (nx + 37, ny + 4), (nx + 46, ny - 30, 1)], T)
    c.solid(p, K, S, (22, -10), 5.5, 3.5, print_, L, (-7, 7), .62)
    nx, ny = neck
    c.ink([(nx - 25, ny - 12, 1), (nx - 19, ny + 2), (nx, ny + 13), (nx + 19, ny + 2), (nx + 25, ny - 12, 1)], 3.5, 1)
    c.fill([(nx - 25, ny - 12, 1), (nx - 19, ny + 2), (nx, ny + 13), (nx + 19, ny + 2), (nx + 25, ny - 12, 1)], K)
    crest(c, cx, cy, home, ck)
    for f in folds:
        c.brush(f, 6.5, INK, .5, 0, .25)
    x, y = min(p, key=lambda q: q[0] - q[1] * .4)[:2]
    c.hatch(x + 7, y - 16, 4, (4, 10), (20, -9), 4.6)
    return c


def sleeve(who, r, w, end, bare=None, stripes=True, frayed=False, puff=0):
    """Upper arm in a jersey sleeve. r: shoulder, w: half the cuff, end: where the cloth stops. bare: (skin, shade, r) below it."""
    c = Art(120, 130)
    K, S, L, T, TS, _, _ = kit(who)
    home = who in HOME
    elbow = RIG[who]["elbow"][1]
    if bare:
        col, sh, br = bare
        c.solid(tube(60, 50, br, 60, elbow, br), col, sh, (br * .55, -4), 5, 2)
    cuff = [(60 + w, end - 3, 1), (60, end + 5), (60 - w, end - 1, 1)]
    if frayed:
        cuff = [(60 + w, end - 8, 1), (60 + w * .5, end + 5, 1), (60 + w * .2, end - 4, 1), (60 - w * .3, end + 8, 1), (60 - w * .6, end - 3, 1), (60 - w, end + 5, 1)]
    top = min(r, 15)
    p = [(60, 24 - top), (60 + r * .74, 24 - top * .74), (60 + r, 26), (60 + (r + w) / 2 + puff, (26 + end) / 2), *cuff, (60 - (r + w) / 2 - puff, (26 + end) / 2), (60 - r, 26), (60 - r * .74, 24 - top * .74)]

    def print_():
        if stripes:
            band(c, end - 33, 8, T, 2, 0, 120)
            band(c, end - 21, 4, WHT if home else INK, 2, 0, 120)
        band(c, end - 11, 20, T, 2, 0, 120)
    c.solid(p, K, S, (r * .5, -6), 5, 3, print_, L, (-5, 5), .62)
    c.brush([(60 - w * .9, end - 40), (60 - w * .3, end - 37), (60 + w * .2, end - 42)], 5, INK, .5, 0, .2)
    return c


def shorts(who, r, w, end, r0=None, patch=False):
    """Thigh in wide shorts."""
    c = Art(120, 130)
    _, _, _, _, _, K, S = kit(who)
    home = who in HOME
    p = [(60 - r, 24), (60 - r * .74, 13), (60, 9), (60 + r * .74, 13), (60 + r, 24), (60 + w, end - 4, 1), (60 + w * .2, end + 4), (60 - w, end, 1)]

    def print_():
        c.fill([(60 + r * .2, 0, 1), (60 + r * .58, 0, 1), (60 + w * .66, 130, 1), (60 + w * .24, 130, 1)], YEL if home else RED)
        band(c, end - 10, 24, YEL if home else RED, 2, 0, 120)
        if patch:
            c.fill([(36, 46, 1), (54, 44, 1), (55, 62, 1), (38, 64, 1)], "#7fa8d8")
            for x in (40, 46, 52):
                c.brush([(x, 42), (x, 49)], 3)
    c.solid(p, K, S, (r * .55, -7), 5, 3, print_, NAVYL if home else "#ffffff", (-5, 5), .8 if home else .75)
    c.brush([(60 - w * .7, end - 28), (60 - w * .2, end - 22), (60 + w * .1, end - 26)], 5, INK, .5, 0, .2)
    return c


def boot(c, y, ax, w, toe, K, S, accent, sole="#fff4dc", cap=None):
    """Football boot: y is the sole, ax the ankle centre, w half the ankle, toe how far it points right."""
    h = 40
    p = [(ax - w - 3, y - h, 1), (ax + w + 2, y - h - 2, 1), (ax + w + 8, y - h + 10), (toe - 26, y - 30), (toe - 6, y - 24), (toe, y - 11), (toe - 4, y - 6, 1), (ax - w - 8, y - 6, 1), (ax - w - 10, y - 18)]
    for x in (ax - w, ax + 6, toe - 38, toe - 16):
        c.fill([(x - 7, y - 8, 1), (x + 7, y - 8, 1), (x + 4, y, 1), (x - 4, y, 1)], INK)
    c.ink(p, 5, 2)
    with c.clip(p):
        c.fill(p, K)
        if cap:
            c.fill([(toe - 34, 0, 1), (toe + 10, 0, 1), (toe + 10, y, 1), (toe - 26, y, 1), (toe - 24, y - 18)], cap)
            c.line([(toe - 34, y - 36), (toe - 24, y - 18), (toe - 26, y)], INK, 4)
        c.fill([(ax + 2, y - 8, 1), (ax + 14, y - 30, 1), (ax + 24, y - 30, 1), (ax + 12, y - 8, 1)], accent)
        c.fill([(ax + 18, y - 8, 1), (ax + 29, y - 27, 1), (ax + 37, y - 25, 1), (ax + 27, y - 8, 1)], accent)
        c.cast(p, 9, -9, S, .7)
        c.fill([(0, y - 12, 1), (170, y - 12, 1), (170, y, 1), (0, y, 1)], sole)
        c.line([(0, y - 13), (170, y - 13)], INK, 4)
    for i in range(3):
        c.line([(ax + w + 1 + i * 9, y - h + 3 + i * 3), (ax + w + 11 + i * 9, y - h - 1 + i * 4)], "#ffffff", 4)


def sock(c, who, x0, x1, y0, y1, w0, w1, bands=2, slouch=False):
    home = who in HOME
    K, S = (YEL, YELS) if home else (RED, REDS)
    B = NAVY if home else WHT
    p = [(x0 - w0, y0, 1), (x0 + w0, y0, 1), (x0 * .6 + x1 * .4 + w0 + 1, y0 * .6 + y1 * .4), (x1 + w1, y1, 1), (x1 - w1, y1, 1), (x0 * .6 + x1 * .4 - w0 - 4, y0 * .6 + y1 * .4)]

    def print_():
        for i in range(bands):
            band(c, y0 + 18 + i * 13, 7, B, 2, 0, 130)
    c.solid(p, K, S, (w0 * .6, -3), 5, 2, print_, None, op=.65)
    top = [(x0 - w0 - 4, y0 - 4), (x0, y0 - 2), (x0 + w0 + 4, y0 - 5), (x0 + w0 + 4, y0 + 9), (x0, y0 + 13), (x0 - w0 - 4, y0 + 10)]
    if slouch:
        top = turn(top, -7, x0, y0)
    c.solid(top, WHT, WHTS, (w0 * .6, -2), 4.5, 1.5)


def fist(c, x, y, k, K, S, L=None, tape=False):
    """A big fist hanging down, thumb to the right. (x, y) is the wrist."""
    at = lambda q: [(x + a[0] * k, y + a[1] * k, *a[2:]) for a in q]
    f = at([(-20, -2), (0, -8), (22, -2), (33, 14), (34, 36), (24, 52), (0, 57), (-24, 53), (-33, 34), (-31, 12)])

    def wrap():
        if tape:
            c.fill(at([(-60, 2, 1), (60, -4, 1), (60, 26, 1), (-60, 30, 1)]), "#fff4e0")
            for d in (8, 18):
                c.line(at([(-40, d + 4), (0, d + 3), (40, d - 2)]), "#b79c8c", 3)
    c.solid(f, K, S, (12 * k, -9 * k), 5.5, 3.5, wrap, L, (-6 * k, 5 * k))
    for a, top in ((-15, 35), (1, 35), (16, 37)):
        c.brush(at([(a, 57), (a - 1, 46), (a + 1, top)]), 7 * min(1, k), INK, .6, .1, .3)
    c.solid(at([(10, 4), (26, 4), (37, 18), (35, 34), (22, 39), (6, 37), (2, 29), (14, 25), (8, 15)]), K, S, (5 * k, -5 * k), 4.5, 2, None, L, (-4 * k, 4 * k))


def glove(c, x, y, k):
    """A keeper glove, open and huge."""
    at = lambda q: [(x + a[0] * k, y + a[1] * k, *a[2:]) for a in q]
    p = at([(-27, 2), (26, 0), (34, 14), (46, 8), (56, 20), (50, 40), (36, 52), (32, 72), (22, 81), (13, 74), (6, 85), (-5, 85), (-10, 75), (-20, 81), (-30, 74), (-32, 62), (-42, 60), (-45, 48), (-38, 26)])

    def palm():
        c.fill(at([(-24, 20), (4, 14), (28, 22), (26, 44), (0, 50), (-26, 44)]), "#fff8ec")
        c.line(at([(-22, 32), (2, 27), (24, 33)]), MINTS, 4)
    c.solid(p, MINT, MINTS, (12 * k, -10 * k), 5.5, 3.5, palm, MINTL, (-6 * k, 6 * k), .85)
    for q in ([(13, 76), (12, 62), (14, 54)], [(-10, 77), (-10, 64), (-8, 55)], [(-31, 62), (-27, 56), (-22, 52)], [(35, 52), (32, 42), (34, 34)]):
        c.brush(at(q), 6.5, INK, .6, .1, .3)
    c.solid(at([(-29, -12), (0, -15), (29, -13), (31, 3), (0, 8), (-30, 5)]), NAVY, NAVYS, (8, -3), 5, 2, lambda: c.fill(at([(-8, -20, 1), (12, -20, 1), (12, 12, 1), (-8, 12, 1)]), "#fff8ec"))


def parts(who):
    return globals()["_" + who]()


def _gull():
    W, S, G, GS = "#fbfaf2", "#aab4d2", "#b9c3dc", "#7380a8"
    O, OS, OL = "#ff9a1f", "#c4561c", "#ffc45a"
    t = shirt("gull", [(102, 40, 1), (70, 54), (50, 86), (56, 130), (74, 168), (72, 190, 1), (120, 201), (172, 188, 1), (180, 160), (206, 118), (200, 76), (178, 52), (158, 40, 1), (130, 52)], (130, 48), 164, 108, 1.2,
              folds=([(66, 128), (80, 136), (96, 136)], [(80, 172), (92, 166), (104, 166)]))
    h = Art(140, 150)
    # wing: long blades with black tips
    for p in ([(66, 70), (96, 84), (112, 112), (110, 130, 1), (90, 124), (64, 100)], [(54, 70), (88, 94), (98, 124), (92, 137, 1), (70, 128), (48, 100)], [(44, 60), (68, 92), (74, 122), (66, 137, 1), (46, 122), (34, 90)]):
        h.solid(p, G, GS, (8, -7), 5, 2.5, lambda q=p: h.fill([(q[3][0] - 60, q[3][1] - 20, 1), (q[3][0] + 40, q[3][1] - 32, 1), (200, 200, 1), (-60, 200, 1)], "#2a2638"))
    h.solid([(60, 8), (78, 22), (86, 52), (84, 80), (70, 94), (48, 94), (33, 80), (34, 50), (42, 22)], G, GS, (11, -8), 5, 3, None, "#e2e8f6", (-6, 6))
    h.brush([(44, 70), (52, 80), (62, 76)], 5)
    h.brush([(58, 60), (66, 70), (76, 64)], 5)
    f = Art(170, 140)
    f.solid(tube(60, 24, 10, 58, 106, 8, 8), O, OS, (6, -3), 5, 2)
    sock(f, "gull", 60, 58, 50, 84, 13, 12, 1, True)
    web_foot(f, 58, 94, 130, 152, O, OS, OL, "#ffb84a")
    b = Art(440, 360)
    for p, col in (([(224, 160), (170, 176), (118, 214), (106, 232, 1), (160, 236), (214, 214)], "#2a2638"), ([(226, 150), (170, 152), (112, 178), (94, 196, 1), (150, 206), (214, 200)], W), ([(230, 148), (180, 132), (126, 142), (102, 154, 1), (156, 178), (220, 188)], W)):
        b.solid(p, col, S if col == W else "#151220", (7, -8), 5, 3)
    return {"torso": t, "arm": sleeve("gull", 25, 24, 96), "hand": h, "thigh": shorts("gull", 27, 27, 99), "foot": f, "back": b}


def _troll():
    K, S, L = "#b3a67c", "#75664f", "#d8cc9f"
    M, MS = "#5f9638", "#34612f"
    t = shirt("troll", [(96, 52, 1), (52, 48), (18, 74), (14, 120), (26, 164), (34, 194, 1), (120, 206), (202, 192, 1), (216, 160), (227, 116), (222, 72), (198, 48), (170, 52, 1), (134, 66)], (134, 62), 178, 118, 1.35, 6,
              folds=([(40, 128), (58, 138), (78, 136)], [(44, 178), (62, 170), (78, 172)], [(208, 146), (196, 152), (182, 150)]))
    t.solid(fur([(84, 60), (110, 48), (160, 48), (186, 58), (164, 78), (134, 84), (104, 78)], 20, 7), M, MS, (8, -7), 4.5, 2)
    a = sleeve("troll", 31 - 2, 35, 86, (K, S, 28), puff=3)
    h = Art(140, 150)
    h.solid(tube(60, 30, 23, 66, 84, 28, 32), K, S, (16, -8), 5.5, 3, None, L, (-6, 6))
    h.solid(fur([(30, 40), (46, 40), (46, 66), (36, 78), (28, 60)], 15, 5), M, MS, (4, -5), 4, 1)
    fist(h, 68, 76, 1.08, K, S, L)
    f = Art(170, 140)
    f.solid(tube(60, 26, 22, 62, 74, 24, 24), K, S, (14, -5), 5.5, 3)
    sock(f, "troll", 60, 62, 46, 66, 27, 27, 0)
    bare_foot(f, 106, K, S, L, "#fff0c4")
    f.solid(fur([(38, 72), (62, 62), (90, 68), (76, 80), (50, 82)], 15, 5), M, MS, (4, -5), 4, 1)
    return {"torso": t, "arm": a, "hand": h, "thigh": shorts("troll", 36, 38, 78, patch=True), "foot": f}


def _suckers(c, spots):
    for x, y, r in spots:
        c.ink(oval(x, y, r, r * .9), 2.6, .5)
        c.fill(oval(x, y, r, r * .9), "#ffd9c0")
        c.fill(oval(x - r * .1, y + r * .1, r * .42, r * .4), "#cb3550")


def _inky():
    K, S, L = "#ff7350", "#cb3550", "#ffa27c"
    t = shirt("inky", [(98, 40, 1), (78, 52), (66, 82), (62, 120), (54, 164), (58, 194, 1), (120, 204), (184, 190, 1), (186, 160), (176, 112), (174, 76), (164, 50), (146, 40, 1), (122, 52)], (122, 46), 148, 106, 1.15,
              folds=([(70, 128), (84, 136), (98, 134)], [(68, 178), (82, 170), (94, 172)]))
    h = Art(140, 150)
    tent = [(60, 9), (80, 24), (86, 60), (92, 88), (106, 104), (122, 98), (122, 84), (110, 80), (108, 70, 1), (120, 66), (129, 82), (127, 110), (112, 132), (84, 134), (58, 114), (42, 76), (38, 36), (44, 16)]
    h.solid(tent, K, S, (13, -8), 5.5, 3.5, None, L, (-5, 6))
    _suckers(h, ((74, 42, 6), (78, 62, 7), (84, 82, 8), (95, 100, 8), (110, 110, 7), (124, 102, 5)))
    h.brush([(50, 58), (60, 64), (66, 62)], 5)
    f = Art(170, 140)
    f.solid(tube(60, 24, 20, 60, 90, 17, 19), K, S, (12, -4), 5, 3)
    _suckers(f, ((72, 36, 5),))
    sock(f, "inky", 60, 60, 50, 90, 21, 19, 2)
    boot(f, 122, 60, 18, 146, "#2aa7a0", "#12605f", "#fff8ec")
    b = Art(440, 360)
    for p, s in (([(206, 168), (150, 176), (98, 206), (62, 190), (54, 150), (74, 130), (96, 142, 1), (84, 160), (100, 172), (140, 148), (204, 138)], ((118, 176, 8), (98, 188, 8), (76, 176, 7), (70, 156, 6))),
                 ([(240, 138), (300, 150), (344, 178), (366, 160), (358, 138), (376, 122, 1), (396, 150), (384, 196), (342, 212), (290, 192), (236, 178)], ((312, 182, 8), (336, 194, 8), (360, 188, 7), (376, 168, 6))),
                 ([(214, 160), (168, 196), (138, 248), (102, 262), (84, 246), (66, 262, 1), (86, 292), (132, 292), (172, 252), (228, 196)], ((176, 230, 8), (156, 258, 8), (130, 276, 7), (106, 280, 6))),
                 ([(206, 190), (270, 224), (296, 262), (330, 274), (350, 252), (370, 264, 1), (358, 298), (314, 308), (270, 288), (212, 224)], ((262, 246, 8), (282, 274, 8), (308, 290, 7), (334, 288, 6)))):
        b.solid(p, K, S, (9, -9), 5.5, 3.5)
        _suckers(b, s)
    return {"torso": t, "arm": sleeve("inky", 23, 23, 98), "hand": h, "thigh": shorts("inky", 28, 29, 84), "foot": f, "back": b}


def _king():
    K, S, L, B, BS = "#72c945", "#2f8548", "#a9e86a", "#e6e89a", "#a9b560"
    t = shirt("king", [(98, 46, 1), (66, 54), (42, 84), (28, 130), (28, 172), (50, 194, 1), (120, 204), (192, 192, 1), (218, 168), (222, 128), (206, 84), (184, 54), (156, 46, 1), (126, 58)], (126, 52), 176, 104, 1.2, 4,
              folds=([(46, 110), (58, 120), (74, 120)], [(54, 188), (72, 180), (88, 182)]))
    h = Art(140, 150)
    h.solid(tube(60, 24, 14, 64, 86, 14, 14), K, S, (9, -5), 5, 3, None, L, (-4, 5))
    h.solid([(46, 74), (64, 70), (82, 76), (84, 92), (66, 100), (46, 92)], "#ffd23a", "#d9861a", (8, -4), 4.5, 2)
    for p, (x, y) in (([(48, 92), (36, 108), (30, 126), (44, 128), (56, 112), (64, 98)], (34, 124)), ([(56, 96), (54, 114), (56, 124), (72, 124), (74, 114), (74, 96)], (64, 127)), ([(68, 94), (78, 110), (88, 126), (100, 120), (92, 104), (84, 90)], (96, 125)), ([(74, 88), (94, 94), (108, 102), (114, 92), (98, 82), (82, 80)], (112, 98))):
        h.ink(p, 4.5, 2)
        h.ink(oval(x, y, 12, 11), 4.5, 2)
        h.fill(p, K)
        h.solid(oval(x, y, 12, 11), K, S, (5, -5), 0, 0)
    h.fill([(50, 92), (66, 90), (80, 90), (82, 100), (66, 108), (50, 102)], K)
    h.brush([(52, 98), (64, 102), (78, 98)], 5, S, .3, .1)
    f = Art(170, 140)
    f.solid(tube(60, 26, 18, 58, 78, 15, 18), K, S, (11, -4), 5, 3)
    sock(f, "king", 60, 58, 44, 74, 20, 18, 1)
    web_foot(f, 58, 68, 106, 158, K, S, L, "#9fdc5c")
    b = Art(440, 360)
    cape = [(150, 150, 1), (224, 136), (304, 150, 1), (326, 220), (346, 290, 1), (300, 284), (250, 300), (204, 284), (150, 306), (100, 288), (44, 306, 1), (96, 222)]

    def trim():
        hem = [(30, 296), (100, 278), (150, 294), (204, 272), (250, 288), (300, 272), (360, 284)]
        b.line(hem, INK, 42)
        b.line(hem, WHT, 33)
        for x, y in ((66, 286), (94, 280), (126, 288), (156, 293), (188, 279), (300, 273), (326, 278)):
            b.brush([(x, y - 9), (x + 1, y), (x - 1, y + 10)], 8)
    b.solid(cape, "#8a3fb0", "#4c1f70", (16, -8), 5.5, 4, trim, None, op=.6)
    for x in (104, 134, 300):
        b.brush([(x, 262), (x + (14 if x < 200 else -4), 224), (x + (36 if x < 200 else -12), 176)], 7, INK, .4, 0, .3)
    return {"torso": t, "arm": sleeve("king", 24, 23, 96), "hand": h, "thigh": shorts("king", 33, 35, 74), "foot": f, "back": b}


def _bucket():
    K, S, L = "#e9b48c", "#a3655a", "#ffd9b4"
    t = shirt("bucket", [(94, 42, 1), (62, 46), (32, 64), (30, 110), (38, 156), (42, 194, 1), (120, 204), (198, 192, 1), (204, 152), (214, 108), (210, 64), (184, 46), (152, 42, 1), (122, 54)], (122, 48), 168, 114, 1.2, 2,
              folds=([(46, 146), (62, 152), (78, 150)], [(52, 182), (66, 174), (82, 176)]))
    h = Art(140, 150)
    h.solid(tube(60, 24, 20, 64, 70, 18, 21), YEL, YELS, (12, -5), 5, 3, lambda: band(h, 36, 8, NAVY, 2, 0, 130), op=.65)
    glove(h, 66, 58, .92)
    f = Art(170, 140)
    f.solid(tube(60, 26, 22, 60, 82, 20, 22), K, S, (13, -4), 5, 3)
    # dented shin guard
    sock(f, "bucket", 60, 60, 46, 86, 25, 22, 2)
    f.solid([(58, 52), (82, 52), (86, 68), (78, 84), (62, 82), (56, 68)], "#aebccd", "#66758f", (6, -4), 4, 1.5)
    f.brush([(66, 62), (72, 68), (80, 66)], 4.5)
    boot(f, 118, 60, 21, 152, "#3a3346", "#1a1526", "#62e6b8", cap="#cfdae6")
    return {"torso": t, "arm": sleeve("bucket", 28, 28, 98), "hand": h, "thigh": shorts("bucket", 33, 34, 82), "foot": f}


def _bone(c, x0, y0, x1, y1, r, K, S, knob=1.75):
    """A long bone with knuckled ends."""
    k = r * knob
    p = [(x0 - k * .9, y0 - k * .5), (x0 - k * .4, y0 - k), (x0, y0 - k * .7), (x0 + k * .4, y0 - k), (x0 + k * .95, y0 - k * .4), (x0 + r, y0 + k * .75),
         ((x0 + x1) / 2 + r * .8, (y0 + y1) / 2),
         (x1 + r, y1 - k * .75), (x1 + k * .95, y1 + k * .4), (x1 + k * .4, y1 + k), (x1, y1 + k * .7), (x1 - k * .4, y1 + k), (x1 - k * .95, y1 + k * .4), (x1 - r, y1 - k * .75),
         ((x0 + x1) / 2 - r * .8, (y0 + y1) / 2), (x0 - r, y0 + k * .75)]
    c.solid(p, K, S, (r * .8, -3), 4.5, 2.5)


def _skull():
    K, S = "#f6edd2", "#b9a58f"
    t = Art(240, 220)
    # spine and hip bone below the torn hem
    t.solid([(104, 150), (138, 150), (142, 180), (160, 186), (156, 206), (134, 200), (122, 210), (106, 200), (86, 208), (82, 188), (100, 180)], K, S, (9, -6), 4.5, 2)
    p = [(100, 40, 1), (78, 48), (66, 76), (74, 120), (84, 152), (82, 182, 1), (92, 172, 1), (102, 192, 1), (114, 176, 1), (126, 194, 1), (138, 176, 1), (148, 190, 1), (162, 178, 1), (162, 150), (176, 112), (178, 72), (164, 48), (146, 40, 1), (122, 52)]
    s = shirt("skull", p, (122, 46), 152, 102, 1.1, -10, folds=([(78, 106), (92, 112), (106, 110)], [(80, 124), (94, 130), (108, 128)], [(86, 142), (98, 147), (110, 145)]))
    t.o += [q.replace("url(#c", "url(#s") for q in s.o]
    t.defs = [d for d in t.defs] + [q.replace('id="c', 'id="s') for q in s.defs]
    a = Art(120, 130)
    _bone(a, 60, 34, 60, 96, 8, K, S)
    s = sleeve("skull", 22, 23, 66, None, True, True)
    a.o += [q.replace("url(#c", "url(#s") for q in s.o]
    a.defs += [q.replace('id="c', 'id="s') for q in s.defs]
    h = Art(140, 150)
    _bone(h, 54, 24, 58, 84, 5.5, K, S, 1.7)
    _bone(h, 67, 26, 70, 84, 5.5, K, S, 1.7)
    for q in ((34, 100, 30, 120, 34, 132), (50, 104, 48, 126, 52, 135), (66, 104, 67, 126, 71, 134), (81, 98, 88, 118, 90, 134), (80, 94, 104, 100, 110, 115)):
        x0, y0, x1, y1, x2, y2 = q
        h.line([(x0, y0), (x1, y1), (x2, y2)], INK, 20)
    for q in ((34, 100, 30, 120, 34, 132), (50, 104, 48, 126, 52, 135), (66, 104, 67, 126, 71, 134), (81, 98, 88, 118, 90, 134), (80, 94, 104, 100, 110, 115)):
        x0, y0, x1, y1, x2, y2 = q
        h.line([(x0, y0), (x1, y1 - 4)], K, 10)
        h.line([(x1 + (x2 - x1) * .3, y1 + (y2 - y1) * .3), (x2, y2)], K, 10)
    h.solid([(40, 88), (60, 80), (84, 82), (94, 94), (84, 106), (60, 110), (34, 104)], K, S, (9, -6), 4.5, 2)
    for x in (48, 62, 76):
        h.brush([(x, 108), (x + 1, 100), (x + 3, 94)], 5, INK, .5, 0, .3)
    f = Art(170, 140)
    _bone(f, 60, 24, 60, 98, 8.5, K, S, 1.7)
    sock(f, "skull", 60, 60, 70, 100, 17, 17, 1, True)
    boot(f, 132, 60, 17, 142, "#4a3040", "#24142a", "#f6edd2")
    # toes poke out of the worn boot
    for x, r in ((126, 8), (140, 9)):
        f.solid(oval(x + 4, 112, r + 4, r - 1, 8), K, S, (3, -3), 4, 1)
    return {"torso": t, "arm": a, "hand": h, "thigh": shorts("skull", 24, 27, 94), "foot": f}


def _hound():
    K, S, L = "#b86f3a", "#743a30", "#d99255"
    T, TS = "#f0c78e", "#bd8358"
    t = shirt("hound", [(96, 40, 1), (62, 48), (44, 78), (56, 120), (78, 158), (78, 192, 1), (120, 200), (168, 189, 1), (170, 154), (192, 116), (200, 76), (180, 48), (148, 40, 1), (122, 52)], (122, 46), 158, 104, 1.2,
              folds=([(62, 116), (78, 124), (96, 122)], [(84, 176), (94, 168), (106, 170)]))
    h = Art(140, 150)
    h.solid(tube(60, 24, 17, 64, 88, 15, 22, .38), K, S, (13, -6), 5, 3, None, L, (-5, 5))
    fist(h, 64, 80, 1.0, T, TS, "#ffe4b8")
    f = Art(170, 140)
    f.solid(tube(60, 24, 19, 60, 98, 14, 19, .4, -3), K, S, (11, -4), 5, 3)
    sock(f, "hound", 60, 60, 52, 100, 20, 16, 2)
    boot(f, 132, 60, 17, 150, "#2c2a3c", "#14121f", "#ffc93c")
    b = Art(440, 360)
    b.solid([(236, 176), (196, 190), (150, 182), (116, 146), (104, 96), (112, 64, 1), (136, 96), (156, 132), (184, 150), (226, 150)], K, S, (10, -8), 5.5, 3.5, lambda: b.fill(oval(112, 78, 30, 26), T), L, (-5, 5))
    return {"torso": t, "arm": sleeve("hound", 27, 25, 84, (K, S, 18), puff=1), "hand": h, "thigh": shorts("hound", 27, 29, 98), "foot": f, "back": b}


def _moth():
    K, S, L = "#6a4aa8", "#3a2268", "#9a6fe0"
    C, CS = "#f7e6ff", "#b59ad6"
    t = shirt("moth", [(100, 42, 1), (84, 52), (76, 80), (84, 116), (90, 150), (84, 186, 1), (120, 197), (158, 184, 1), (154, 150), (162, 112), (166, 78), (158, 52), (142, 42, 1), (120, 52)], (120, 46), 142, 104, 1.05,
              folds=([(86, 122), (96, 128), (108, 126)], [(90, 172), (100, 166), (110, 168)]))
    h = Art(140, 150)
    h.solid(tube(60, 24, 11, 62, 90, 10, 10), K, S, (7, -4), 4.5, 2.5, None, L, (-4, 4))
    h.solid(fur([(44, 74), (62, 68), (80, 74), (84, 88), (62, 96), (42, 90)], 16, 6), C, CS, (8, -6), 4.5, 2)
    for p in ([(48, 94), (38, 112), (36, 134, 1), (50, 122), (60, 100)], [(56, 96), (54, 120), (60, 138, 1), (70, 120), (70, 98)], [(66, 94), (74, 116), (90, 134, 1), (90, 112), (80, 92)], [(74, 88), (94, 98), (112, 112, 1), (106, 92), (88, 82)]):
        h.solid(p, K, S, (5, -4), 4.5, 2)
    f = Art(170, 140)
    f.solid(tube(60, 24, 12, 60, 92, 11, 11), K, S, (7, -4), 4.5, 2.5)
    sock(f, "moth", 60, 60, 54, 92, 14, 14, 2)
    boot(f, 124, 60, 14, 138, "#ffcf6a", "#b86a2a", "#553494")
    b = Art(440, 360)
    W, WS = "#b48af0", "#6a44b4"
    for s in (1, -1):
        m = (lambda q: [(220 + (a[0] - 220) * s, a[1], *a[2:]) for a in q]) if s < 0 else (lambda q: q)
        low = m([(226, 176), (284, 196), (336, 236), (350, 288), (324, 322, 1), (306, 300, 1), (284, 330, 1), (262, 300, 1), (240, 310), (226, 240)])

        def lower(m=m):
            b.fill(m(oval(300, 262, 24, 26)), "#ffcf6a")
            b.fill(m(oval(300, 262, 12, 14)), INK)
        b.solid(low, "#8e62d6", "#4c2b92", (9, -10), 5.5, 3.5, lower)
        up = m([(226, 178), (236, 120), (284, 62), (350, 24), (420, 22, 1), (424, 70), (404, 110, 1), (412, 140), (384, 178, 1), (340, 206), (270, 206)])

        def upper(m=m):
            b.fill(m([(420, 0, 1), (440, 0, 1), (440, 200, 1), (360, 220, 1), (380, 160), (388, 110), (396, 60)]), "#5a35a6")
            b.ink(m(oval(340, 112, 36, 36)), 4, 0)
            b.fill(m(oval(340, 112, 36, 36)), "#ffe23f")
            b.fill(m(oval(340, 112, 23, 23)), "#f5423f")
            b.fill(m(oval(340, 112, 12, 12)), INK)
            b.fill(m(oval(346, 105, 5, 5)), "#ffffff")
            b.brush(m([(236, 170), (270, 136), (300, 124)]), 7, WS, .3, 0, .3)
            b.brush(m([(240, 182), (290, 176), (350, 170)]), 7, WS, .3, 0, .3)
        b.solid(up, W, WS, (11, -10), 5.5, 3.5, upper, "#d9bcff", (-7, 8), .75)
    return {"torso": t, "arm": sleeve("moth", 20, 20, 84, (K, S, 12)), "hand": h, "thigh": shorts("moth", 22, 23, 88), "foot": f, "back": b}


def _chilli():
    K, S, L = "#c4161c", "#760a2e", "#f5573c"
    t = shirt("chilli", [(96, 42, 1), (66, 48), (52, 74), (62, 116), (80, 152), (80, 190, 1), (120, 199), (166, 187, 1), (166, 150), (184, 114), (190, 76), (174, 48), (144, 42, 1), (120, 54)], (120, 48), 154, 104, 1.15,
              folds=([(66, 118), (82, 126), (98, 124)], [(86, 174), (96, 167), (108, 168)]))
    h = Art(140, 150)
    h.solid(tube(60, 24, 15, 64, 82, 18, 27, .5), K, S, (15, -7), 5.5, 3, None, L, (-5, 6))
    h.brush([(52, 46), (60, 56), (58, 70)], 5, S, .4, .1)
    fist(h, 66, 76, 1.1, K, S, L, True)
    f = Art(170, 140)
    f.solid(tube(60, 24, 16, 60, 98, 14, 17, .4), K, S, (10, -4), 5, 3)
    sock(f, "chilli", 60, 60, 50, 98, 18, 17, 2)
    boot(f, 130, 60, 18, 148, "#26202e", "#120d18", "#ffb41f")
    return {"torso": t, "arm": sleeve("chilli", 24, 24, 76, (K, S, 17)), "hand": h, "thigh": shorts("chilli", 26, 28, 94), "foot": f}


def _yeti():
    K, S = "#f7f9ff", "#9db0dc"
    F, FS, FL = "#63a8ea", "#2f5fae", "#93cdfb"
    t = Art(240, 220)
    t.solid(fur([(60, 150), (180, 150), (222, 176), (206, 186), (120, 192), (36, 186), (20, 176)], 26, 8, .2), K, S, (10, -8), 5, 3)
    s = shirt("yeti", [(94, 48, 1), (54, 52), (22, 80), (14, 126), (20, 172), (36, 188, 1), (120, 196), (206, 186, 1), (222, 168), (228, 122), (218, 78), (194, 52), (162, 48, 1), (128, 60)], (128, 54), 180, 116, 1.3, -2,
              folds=([(34, 148), (52, 156), (70, 154)], [(40, 176), (58, 168), (74, 170)]))
    t.o += [q.replace("url(#c", "url(#s") for q in s.o]
    t.defs += [q.replace('id="c', 'id="s') for q in s.defs]
    a = sleeve("yeti", 29, 33, 74, None, puff=3)
    b = Art(120, 130)
    b.solid(fur([(34, 60), (88, 60), (92, 88), (80, 102), (40, 102), (28, 88)], 22, 7, .2), K, S, (12, -6), 5, 3)
    b.o += [q.replace("url(#c", "url(#s") for q in a.o]
    b.defs += [q.replace('id="c', 'id="s') for q in a.defs]
    h = Art(140, 150)
    h.solid(fur(tube(60, 37, 22, 64, 72, 24, 27), 20, 5, .3), K, S, (14, -7), 5, 3)
    glove(h, 67, 56, .92)
    f = Art(170, 140)
    f.solid(fur(tube(60, 37, 22, 60, 66, 26, 26), 20, 5, .3), K, S, (13, -6), 5, 3)
    bare_foot(f, 106, F, FS, FL, "#fff8e2", True)
    sock(f, "yeti", 60, 60, 50, 64, 30, 30, 0)
    f.solid(fur([(30, 68), (60, 64), (92, 68), (90, 82), (60, 86), (30, 84)], 20, 7, .2), K, S, (8, -6), 4.5, 2)
    return {"torso": t, "arm": b, "hand": h, "thigh": shorts("yeti", 36, 39, 76), "foot": f}
