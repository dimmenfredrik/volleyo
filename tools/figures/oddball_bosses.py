"""Oddballs that lead a team of their own: the bosses of the acts. Spike of the dunes, Rocket of the bog."""
import random

from oddball_lib import *

SHORTS = ("#2f3a6e", "#1e274f")
STUD = ("#4a4458", "#2d283a")


# ---------- shared bodies ----------
def shirt(a, wide=0, marks=()):
    w = wide
    torso(a, [(82 - w, 76), (158 + w, 76), (174 + w, 94), (172 + w, 132), (168 + w, 178), (120, 186), (72 - w, 178), (66 - w, 132), (66 - w, 94)],
          KEY, SHORTS, (146, 116, 60 + w, 84), [(72 - w, 166), (168 + w, 166), (170 + w, 190), (122, 198), (70 - w, 190)], marks)


def leg_and_boot(a, leg, r, shoe):
    a.shape(tube([(60, 24), (60, 60)], (r, r)), leg, (67, 40, r, 60), 8)
    a.shape(blob([(45, 44), (75, 44), (76, 60), (44, 60)], .6, 2), KEY, (68, 48, 20, 30), 6)
    boot(a, shoe, 84, 34, 124, 32, 6)


# ==================== SPIKE, THE CACTUS KEEPER ====================
CACTUS = ("#5fbf55", "#2f8a4c")
RIB = "#1f6b40"
PETAL = ("#ff9b2f", "#e0651c")


def spikes(a, poly, step=30, long=15, seed=2, skip=lambda p: False):
    """Short thorns standing out from an outline. Draw them before the shape itself."""
    rnd = random.Random(seed)
    n, run = len(poly), 0.0
    area = sum(poly[i - 1][0] * poly[i][1] - poly[i][0] * poly[i - 1][1] for i in range(n))
    turn = 1 if area > 0 else -1
    for i in range(n):
        run += math.dist(poly[i], poly[i - 1])
        if run <= step:
            continue
        run = rnd.uniform(-5, 5)
        p, q = poly[i], poly[(i + 2) % n]
        d = math.dist(p, q) or 1
        nx, ny = (q[1] - p[1]) / d * turn, -(q[0] - p[0]) / d * turn
        if not skip(p):
            a.brush([(p[0] - nx * 3, p[1] - ny * 3), (p[0] + nx * long * .5, p[1] + ny * long * .5), (p[0] + nx * long, p[1] + ny * long)], 6, ends=(1, .15), amp=0)


def stuck_ball(a, x, y, r, rot=0):
    """The ball he never gives back."""
    b = ell(x, y, r, r, 0, 1, 3)
    a.shape(b, WHITE, (x + r * .3, y - r * .3, r, r), 8)
    a.fill(star(x, y, r * .40, rot, 5, .81), INK)
    for k in range(5):
        t = math.radians(rot) + k * 2 * math.pi / 5
        u, v = math.sin(t), -math.cos(t)
        a.ink([(x + u * r * .4, y + v * r * .4), (x + u * r * .72, y + v * r * .72)], 4, closed=False)
        a.fill(clip(ell(x + u * r * 1.02, y + v * r * 1.02, r * .32), b), INK)


def spike_head(a, m):
    nub = tube([(112, 214), (60, 206), (54, 144)], (22, 24, 20))
    spikes(a, nub, 26, 12)
    a.shape(nub, CACTUS, (74, 150, 46, 70), 8)
    head = blob([(104, 322), (92, 240), (96, 150), (122, 84), (180, 60), (238, 84), (264, 150), (268, 240), (256, 322), (180, 334)], 1.4, 4)
    spikes(a, head, 27, 14, 5, lambda p: p[1] > 300)
    a.shape(head, CACTUS, (214, 170, 92, 170), 9)
    for x0, x1, x2 in ((140, 122, 128), (182, 180, 180), (222, 240, 234)):
        a.brush([(x0, 82), (x1, 170), (x2, 318)], 4.5, RIB, (.2, .3))
    for x, y in ((112, 240), (154, 296), (212, 300), (252, 236), (160, 104), (206, 106)):
        for d in (-7, 0, 7):
            a.brush([(x, y), (x + d * .5, y - 5), (x + d, y - 10)], 3.4, ends=(1, .2), amp=0)
    stuck_ball(a, 206, 46 if m != "hurt" else 50, 34, 20 if m != "hurt" else 60)
    if m == "blink":
        shut(a, 150, 176, 33, 34, CACTUS[1], .2, seed=2)
        shut(a, 222, 172, 30, 31, CACTUS[1], .2, seed=3)
    elif m == "hurt":
        spiral(a, 150, 176, 32, 2.3, 5, seed=2)
        spiral(a, 222, 172, 29, 2.3, 5, seed=3, spin=-1)
    else:
        lid = .10 if m == "head" else 0
        eye(a, 150, 176, 34, 37, (8, 2), 7, lid, 14, CACTUS[1], .10, 0, seed=2)
        eye(a, 222, 172, 30, 33, (5, 3), 6.5, lid + .04, -16, CACTUS[1], .12, 0, seed=3)
    up = -8 if m == "yell" else 0
    if m == "hurt":
        a.brush([(116, 138), (146, 124), (176, 122)], 10)
        a.brush([(202, 118), (228, 118), (254, 132)], 10)
    else:
        a.brush([(118, 128 + up), (150, 122 + up), (180, 140 + up)], 10)
        a.brush([(202, 136 + up), (226, 116 + up), (254, 124 + up)], 10)
    if m == "yell":
        hole = blob([(130, 230), (180, 224), (242, 226), (252, 262), (232, 304), (180, 310), (136, 288)], 1, 5)
        mouth(a, hole, row(132, 248, 224, 250, 6, 5, (), 0, .12) + row(140, 240, 314, 288, 6, 8, (3,), 0, .12), (190, 300, 34, 16))
    elif m == "hurt":
        hole = blob([(142, 244), (180, 236), (226, 242), (230, 262), (184, 272), (146, 262)], 1, 5)
        mouth(a, hole, row(144, 228, 236, 250, 5, 5, (2,), 0, .12))
    else:
        hole = blob([(130, 236), (180, 228), (240, 232), (248, 250), (228, 272), (178, 276), (138, 264)], 1, 5)
        mouth(a, hole, row(134, 246, 228, 252, 6, 5, (), 0, .12) + row(138, 240, 280, 254, 6, 8, (3,), 0, .12))
    for k in range(6):                            # the flower on his arm
        a.shape(ell(54 + 16 * math.cos(k * 1.047), 114 + 16 * math.sin(k * 1.047), 10, 8, k * 60), PETAL, None, 5)
    a.shape(ell(54, 114, 8), "#ffe066", None, 4.5)


def spike_torso(a):
    shirt(a, 4, [(band(104, 116), "#ffffff"), (band(116, 144), MINT[0])])


def spike_arm(a):
    sleeve(a, KEY, 52, 18, 19, "#ffffff", 5)


def spike_hand(a):
    """A thorny mitt with a wristband. No fingers needed: the ball stays on."""
    p = tube([(60, 22), (60, 62), (56, 101)], (17, 25, 28))
    spikes(a, p, 22, 11, 3, lambda q: q[1] < 44)
    a.shape(p, CACTUS, (72, 70, 26, 60), 8)
    a.brush([(58, 72), (56, 96), (54, 120)], 4, RIB, (.2, .2))
    a.shape(blob([(34, 48), (86, 46), (88, 66), (33, 68)], .5, 4), MINT, (72, 50, 34, 20), 7)


def spike_thigh(a):
    short(a, SHORTS, 42, 20, 21)


def spike_foot(a):
    leg_and_boot(a, CACTUS, 11, STUD)


# ==================== ROCKET, THE SNAIL ====================
SNAIL = ("#f2cf6a", "#bd8a3a")
SHELL = ("#ff7a4a", "#b83a3f")
GOGGLE = ("#8a5a34", "#573320")


def rocket_head(a, m):
    droop = 26 if m == "hurt" else 0
    lift = -6 if m == "yell" else 0
    eyes = ((118 - droop * .5, 80 + droop + lift, 35, 2), (244 + droop * .5, 62 + droop + lift, 40, 3))
    for (x0, bend), (x1, y1, r, s) in zip(((158, -14), (214, 13)), eyes):
        a.shape(tube([(x0, 196), (x0 + bend, 146), (x1, y1 + 26)], (15, 12, 13)), SNAIL, (x0 + 10, 140, 16, 80), 8)
    jaw = 18 if m == "yell" else 0
    head = blob([(110, 326), (92, 262), (106, 196), (154, 164), (214, 162), (272, 186), (318, 226), (322, 260 + jaw * .5), (282, 284 + jaw), (240, 298 + jaw * .6), (236, 328), (170, 336)], 1.3, 4)
    a.shape(head, SNAIL, (228, 214, 100, 110), 9)
    for x, y, r in ((122, 230, 8), (134, 254, 5), (116, 282, 6)):
        a.fill(ell(x, y, r, r * .8), "#d9a648")
    if m == "hurt":
        a.brush([(204, 262), (232, 248), (262, 258), (296, 244)], 8)
    else:
        low = 278 + jaw
        hole = blob([(196, 244), (250, 248), (312, 234), (304, 262 + jaw * .7), (262, low), (214, 272 + jaw * .6)], 1, 5)
        mouth(a, hole, row(200, 308, 238, 256, 8, 3, (), -.02, .15) + row(210, 296, low + 4, low - 16, 7, 4, (), -.08, .15), (250, low, 34, 9) if jaw else None)
    a.brush([(188, 236), (194, 250), (206, 258)], 6)
    a.brush([(284, 204), (296, 200), (304, 208)], 5)
    for x, y, r, s in eyes:
        a.shape(ell(x, y, r + 11, r + 10, 0, 1.2, s), GOGGLE, (x + 10, y - 10, r + 4, r + 4), 8)
        if m == "blink":
            shut(a, x, y, r, r, SNAIL[1], .2, seed=s)
        elif m == "hurt":
            spiral(a, x, y, r, 2.3, 5, seed=s)
        else:
            eye(a, x, y, r, r, (10, 3), 8, .24 if m == "head" else 0, 14 if s == 2 else -14, SNAIL[1], .06 if m == "head" else 0, 0, "#eafcff", seed=s)
    a.shape(blob([(98, 204), (152, 176), (214, 174), (266, 190), (268, 208), (214, 194), (152, 198), (98, 226)], .8, 3), KEY, (220, 184, 70, 20), 7)   # sweatband


def rocket_back(a):
    """The shell, with a rocket strapped under it. Drawn 104 to the right: see "back_at" in the rig."""
    o = 104
    put = lambda pts: [(p[0] + o, *p[1:]) for p in pts]
    a.shape(blob(put([(20, 236), (-24, 214), (-78, 238, 1), (-46, 246), (-92, 272, 1), (-40, 274), (18, 282)]), 1, 3), PETAL, (o, 250, 40, 20), 8)
    a.fill(blob(put([(20, 246), (-10, 236), (-44, 254, 1), (-8, 268), (18, 272)]), 1, 3), "#fff2a8")
    a.shape(blob(put([(16, 222, 1), (40, 232), (40, 286), (14, 298, 1)]), .6, 3), ("#6a6684", "#3d3956"), (34 + o, 244, 16, 30), 8)
    a.shape(blob(put([(38, 226), (150, 222), (204, 240), (226, 260, 1), (204, 280), (150, 294), (38, 290)]), 1, 4), ("#eef0fa", "#9fa3c4"), (140 + o, 240, 100, 26), 8,
            [(put([(64, 200), (88, 200), (88, 310), (64, 310)]), KEY[0])])
    x, y = 120 + o, 136
    shell = blob([(x + 116 * math.cos(t * .5236) * (1 + .035 * (t % 2)), y + 112 * math.sin(t * .5236)) for t in range(12)], 1.6, 4)
    a.shape(shell, SHELL, (x + 30, y - 24, 98, 94), 9)
    a.brush([(x + 8 + 92 * (1 - i / 40) * math.cos(i * .32), y + 4 + 92 * (1 - i / 40) * math.sin(i * .32)) for i in range(38)], 9, "#7a1f36", (.8, .3), amp=.5)


def rocket_torso(a):
    shirt(a, 0, [(band(118, 132), "#ffffff")])


def rocket_arm(a):
    sleeve(a, KEY, 52, 17, 18, "#ffffff", 5)


def rocket_hand(a):
    a.shape(tube([(60, 24), (60, 62)], (10, 10)), SNAIL, (67, 40, 10, 60), 8)
    parts = [ell(60, 84, 23, 21, 0, .8, 3)] + [tube([(x, 94), (y, 114)], (9, 9)) for x, y in ((45, 40), (60, 60), (75, 80))]
    a.union(parts, SNAIL, [(68, 78, 24, 20)] + [(72, 104, 40, 20)] * 3)


def rocket_thigh(a):
    short(a, SHORTS, 42, 19, 20)


def rocket_foot(a):
    leg_and_boot(a, SNAIL, 11, ("#f0503c", "#a82a24"))
