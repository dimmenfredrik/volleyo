"""Oddballs, characters beyond the first ten. They play for either team."""
import oddball_home as gull
from oddball_lib import *

# ==================== ZAZZO, THE CHAMELEON MAGICIAN ====================
CHAM = ("#7bd84a", "#4fa52e")
SPOT = "#f7d74a"
HAT = ("#3a3346", "#241f2e")
GLOVE = ("#ffffff", "#c8d0e4")
TONGUE = ("#f2768b", "#c94f68")


def top_hat(a, dy=0, tilt=-8):
    brim = move(blob([(78, 104), (130, 92), (210, 88), (262, 96), (266, 112), (200, 112), (130, 116), (82, 122)], .6, 3), 0, dy, tilt, (170, 104))
    crown = move(blob([(112, 104), (106, 54), (112, 20), (176, 12), (232, 20), (236, 56), (228, 100)], .8, 4), 0, dy, tilt, (170, 104))
    a.shape(crown, HAT, (190, 50, 60, 70), 8, [(move(band(78, 96), 0, dy, tilt, (170, 104)), KEY[0])])
    a.shape(brim, HAT, None, 8)
    a.fill(move(ell(146, 40, 8, 22, -6), 0, dy, tilt, (170, 104)), "#5a5168")


def cham_skull(a, jaw=0):
    crest = blob([(96, 196), (104, 130), (140, 98), (190, 104), (170, 150), (140, 196)], 1, 2)
    a.shape(crest, CHAM, (150, 130, 50, 60), 8)
    head = blob([(70, 270), (78, 200), (126, 156), (200, 150), (266, 170), (306, 206), (300, 246 + jaw * .3), (240, 276 + jaw), (160, 304), (100, 300)], 1.2, 3)
    a.shape(head, CHAM, (200, 210, 110, 80), 8.5, [(ell(x, y, 15, 10, r), SPOT) for x, y, r in ((116, 250, 20), (150, 282, -10), (96, 216, 40))])
    for x in (186, 206):                         # nostril and a scale crease
        pass
    a.dot(296, 214, 3.5)
    return head


def turret(a, x, y, look, mode, seed):
    a.shape(ell(x, y, 36, 34, 0, 1, seed), CHAM, (x - 8, y - 6, 30, 26), 8)
    if mode == "shut":
        a.brush([(x - 18, y + 2), (x, y + 8), (x + 18, y + 2)], 8)
    elif mode == "spiral":
        spiral(a, x, y, 17, 2.2, 4.5, seed=seed, ow=5)
    else:
        a.shape(ell(x, y, 16, 16), "#ffffff", None, 5)
        a.dot(x + look[0], y + look[1], 7)
        a.fill(ell(x + look[0] - 2, y + look[1] - 3, 2.5, 2), "#ffffff")


def bow_tie(a, y=318):
    for s in (-1, 1):
        a.shape(blob([(180, y), (180 + s * 30, y - 14), (180 + s * 32, y + 14)], .5, 4), HAT, None, 6.5)
    a.shape(ell(180, y, 9, 9), HAT, None, 6)


def chameleon_head(a, m):
    jaw = 26 if m == "yell" else 0
    if m != "yell":
        tongue_pts = [(272, 248), (306, 262), (334, 244), (334, 214), (314, 206)] if m != "hurt" else [(250, 262), (262, 292), (250, 318)]
        a.shape(tube(tongue_pts, (8, 8, 7, 7, 11)[:len(tongue_pts)]), TONGUE, None, 6)
    cham_skull(a, jaw)
    if m == "yell":
        hole = blob([(196, 236), (300, 230), (290, 270), (240, 292), (200, 270)], .7, 4)
        mouth(a, hole, row(214, 296, 232, 242, 6, 3, (), 0, .3), (250, 282, 34, 12))
        a.shape(tube([(244, 270), (288, 262), (324, 238), (336, 202)], (10, 10, 9, 12)), TONGUE, None, 6.5)
    else:
        a.brush([(196, 250), (240, 246), (286, 236)] if m != "hurt" else [(196, 258), (240, 252), (270, 260)], 7)
        a.brush([(190, 242), (184, 252), (192, 262)], 6)
    mode = {"blink": "shut", "hurt": "spiral"}.get(m, "open")
    turret(a, 150, 206, (-9, -4) if m == "head" else (2, -6), mode, 2)
    turret(a, 238, 200, (9, 3) if m == "head" else (2, -6), mode, 3)
    if m == "yell":
        a.brush([(118, 162), (146, 170), (174, 168)], 10)
        a.brush([(206, 164), (236, 160), (264, 168)], 10)
    top_hat(a, -2 if m == "yell" else 0, 8 if m == "hurt" else -8)
    bow_tie(a)


def chameleon_torso(a):
    torso(a, [(88, 62), (150, 62), (168, 84), (170, 120), (164, 152), (160, 178), (120, 186), (80, 178), (72, 150), (70, 108), (74, 80)], KEY, HAT,
          (142, 112, 54, 90), [(74, 166), (166, 166), (168, 190), (122, 198), (72, 190)], [(band(64, 76), "#ffffff")])


def chameleon_arm(a):
    sleeve(a, KEY, 50, 17, 18, "#ffffff", 5)


def chameleon_hand(a):
    """A magician's white glove, three fat fingers."""
    a.shape(tube([(60, 24), (60, 62)], (9, 9), .8, 2), CHAM, (67, 40, 11, 60), 8)
    parts = [ell(60, 84, 24, 22, 0, .8, 3)] + [tube([(x0, 92), (x1, 118)], (9, 10)) for x0, x1 in ((46, 40), (60, 60), (74, 80))]
    a.union(parts, GLOVE, [(68, 78, 24, 20)] + [(70, 104, 30, 20)] * 3)
    a.shape(blob([(36, 66), (84, 66), (86, 76), (34, 76)], .5, 4), GLOVE, None, 6)


def chameleon_thigh(a):
    a.shape(tube([(60, 24), (60, 46)], (10, 10)), CHAM, None, 8)
    short(a, HAT, 36, 19, 21)


def chameleon_foot(a):
    a.shape(tube([(60, 24), (60, 58)], (10, 10)), CHAM, (67, 40, 11, 60), 8)
    a.shape(blob([(45, 40), (75, 40), (76, 60), (44, 60)], .6, 2), KEY, (68, 48, 20, 30), 7)
    boot(a, HAT, 82, 34, 122, 32, 6)


def chameleon_back(a):
    """The curled tail."""
    pts = [(206, 240), (170, 262), (130, 262), (100, 236), (100, 200), (124, 180), (152, 186), (160, 210), (142, 226), (124, 214)]
    a.shape(tube(pts, (16, 15, 14, 13, 12, 11, 10, 9, 8, 7)), CHAM, (150, 250, 80, 30), 8)
    for x, y in ((150, 262), (104, 220)):
        a.fill(ell(x, y, 6, 4), SPOT)


# ==================== AGENT BILL, THE SPY PLATYPUS ====================
# Brown, not teal, and a beret, not a hat: he is nobody else's secret agent.
BROWN = ("#a8774a", "#7a5232")
BILLC = ("#3b3a45", "#26252e")
COAT = ("#c9a46a", "#9a7a44")
SHADES = ("#1d1b26", "#12111a")
TASH = "#2b2018"


def beret(a, dy=0, tilt=0):
    cap = move(blob([(100, 132), (124, 92), (180, 78), (240, 92), (258, 120), (210, 120), (150, 126)], .8, 7), 0, dy, tilt, (180, 110))
    a.shape(cap, KEY, (190, 96, 60, 30), 8)
    a.shape(move(ell(186, 78, 8, 8), 0, dy, tilt, (180, 110)), KEY, None, 5)


def platypus_skull(a, jaw=0):
    a.shape(blob([(96, 300), (110, 264), (150, 286), (200, 290), (244, 268), (262, 300), (240, 326), (176, 334), (112, 326)], .6, 2), COAT, (176, 300, 100, 30), 7.5)
    head = blob([(96, 270), (84, 190), (110, 130), (170, 110), (230, 126), (258, 180), (250, 250), (200, 292), (130, 292)], 1.1, 3)
    a.shape(head, BROWN, (190, 190, 90, 120), 8.5)
    if jaw:
        low = blob([(210, 236), (262, 240 + jaw * .5), (322, 236 + jaw), (300, 262 + jaw), (240, 262 + jaw * .6), (212, 252)], .6, 5)
        a.shape(low, BILLC, None, 7.5)
        a.fill(blob([(222, 242), (300, 244 + jaw * .7), (292, 254 + jaw * .8), (228, 252)], .4, 6), "#f2768b")
    bill = blob([(206, 196), (262, 180), (330, 186), (348, 214), (330, 240 - jaw * .3), (264, 244 - jaw * .4), (210, 236)], .8, 4)
    a.shape(bill, BILLC, (300, 200, 70, 30), 8)
    a.dot(310, 200, 4, "#55545f")
    a.dot(326, 202, 4, "#55545f")


def shades(a, dy=0, tilt=0, lens=True):
    for x in (146, 214):
        g = move(blob([(x - 30, 160), (x + 30, 158), (x + 28, 184), (x, 194), (x - 26, 186)], .6, x), 0, dy, tilt, (180, 170))
        a.shape(g, SHADES, None, 7)
        if lens:
            a.fill(move(ell(x - 12, 168, 8, 4, -15), 0, dy, tilt, (180, 170)), "#7fa8ff")
    a.ink([move([(176, 166), (184, 166)], 0, dy, tilt, (180, 170))][0], 6, closed=False)


def moustache(a, droop=0):
    a.shape(blob([(214, 236), (246, 230), (270, 240 + droop), (250, 254 + droop), (228, 250)], .6, 6), TASH, None, 6)


def platypus_head(a, m):
    platypus_skull(a, 22 if m == "yell" else 0)
    if m == "blink":
        # the glasses slip a little: eyes shut above the rims
        shut(a, 146, 150, 18, 10, BROWN[0], .2, seed=2)
        shut(a, 214, 148, 18, 10, BROWN[0], .2, seed=3)
        shades(a, 10)
    elif m == "hurt":
        spiral(a, 146, 158, 17, 2.2, 4.5, seed=2, ow=5)
        shades(a, 24, 18, False)
    elif m == "yell":
        a.brush([(116, 140), (146, 150), (172, 146)], 10)
        a.brush([(196, 144), (222, 140), (250, 132)], 10)
        shades(a, 4)
    else:
        shades(a)
    moustache(a, 18 if m == "hurt" else 0)
    beret(a, -4 if m == "yell" else 0, 14 if m == "hurt" else 0)


def platypus_torso(a):
    """A belted trench coat, collar up."""
    torso(a, [(84, 62), (156, 62), (172, 84), (174, 122), (168, 156), (166, 184), (120, 192), (74, 184), (68, 152), (66, 110), (70, 80)], COAT, BILLC,
          (144, 112, 56, 90), [(74, 166), (166, 166), (168, 190), (122, 198), (72, 190)], [(band(140, 154), KEY[0])])
    a.ink([(120, 64), (118, 140)], 4.5, closed=False)        # the coat's front edge
    for y in (92, 118):
        a.dot(132, y, 4.5)
    a.shape(blob([(104, 146), (136, 146), (136, 156), (104, 156)], .3, 3), "#e8d27a", None, 5)   # buckle


def platypus_arm(a):
    sleeve(a, COAT, 56, 19, 20, KEY[1], 5)


def platypus_hand(a):
    """A webbed paw."""
    a.shape(tube([(60, 24), (60, 62)], (9, 9), .8, 2), BROWN, (67, 40, 11, 60), 8)
    a.shape(blob([(36, 74), (84, 74), (90, 108), (74, 118), (60, 112), (46, 118), (30, 108)], .6, 4), BROWN, (68, 88, 22, 24), 8)
    for x in (46, 60, 74):
        a.ink([(x, 96), (x, 110)], 4, closed=False)


def platypus_thigh(a):
    a.shape(tube([(60, 24), (60, 46)], (10, 10)), BROWN, None, 8)
    short(a, BILLC, 40, 19, 20)


def platypus_foot(a):
    a.shape(tube([(60, 24), (60, 58)], (10, 10)), BILLC, (67, 40, 11, 60), 8)
    boot(a, SHADES, 82, 34, 122, 30, 6, KEY[0])


def platypus_back(a):
    """The flat beaver tail, peeking out under the coat."""
    tail = blob([(160, 232), (230, 226), (276, 246), (282, 280), (250, 302), (196, 300), (164, 276)], .8, 3)
    a.shape(tail, BROWN, (230, 260, 60, 30), 8)
    for x in range(196, 270, 18):
        a.ink([(x, 248), (x - 6, 290)], 3.5, closed=False)


# ==================== DOCKER, FOREMAN OF THE GULL HARBOUR CREW ====================
# A storm gull twice as wide as the others: slate feathers, one eye, a beak like a shovel with a gold
# tooth, a hard hat with a lamp, a rope round the neck and crane hooks for hands.
SLATE = ("#7484a6", "#46536f")
MASK = ("#f1f0ea", "#bcc3d2")
BILL = ("#ffb02e", "#d9741b")
STEEL = ("#c6cedd", "#7f8aa3")
ROPE = ("#e3bd7c", "#a97c42")
HARD_HAT = ("#ffd23c", "#e0941c")
STRIP = "#f4f7e4"
WORK = ("#4d566b", "#333b4e")


def docker_head(a, m):
    head = blob([(56, 318, 1), (40, 250), (44, 170), (70, 112), (130, 84), (206, 80), (262, 104), (286, 156), (280, 220), (276, 270),
                 (292, 316, 1), (250, 328), (226, 316, 1), (196, 334), (168, 318, 1), (138, 334), (110, 318, 1), (82, 332)], 1.4, 5)
    a.shape(head, SLATE, (212, 178, 118, 170), 9)
    a.fill(blob([(96, 190), (112, 132), (176, 112), (246, 118), (272, 160), (268, 230), (222, 286), (150, 286), (106, 246)], 1, 3), MASK[0])
    for x, y in ((122, 262), (138, 274), (156, 268), (172, 284), (190, 276), (134, 250), (208, 288)):       # stubble
        a.brush([(x, y), (x + 3, y + 8)], 3.6, "#7c869c", (1, .4), amp=0)
    low_y = 30 if m == "yell" else 0
    low = blob([(164, 226), (240, 238), (318, 230 + low_y * .4), (346, 222 + low_y, 1), (344, 262 + low_y), (300, 290 + low_y), (226, 284 + low_y), (176, 256)], .8, 5)
    if m == "yell":
        mouth(a, blob([(166, 200), (240, 190), (326, 200), (334, 250), (250, 280), (180, 250)], .8, 4), tongue=(250, 266, 48, 24, -12), w=7)
    else:
        a.fill(blob([(176, 220), (250, 224), (334, 222), (336, 244), (250, 246), (180, 240)], .4, 4), "#4a1226")
    a.shape(low, BILL, (250, 236 + low_y, 86, 32), 8.5, [(ell(300, 268 + low_y, 17, 12, -10), "#e0332c")])
    up = blob([(152, 206), (182, 166), (240, 148), (304, 152), (342, 176), (354, 214), (349, 256, 1), (330, 230), (290, 222), (232, 230), (174, 230)], .8, 6)
    lift = -12 if m == "yell" else 0
    a.shape(move(up, 0, lift), BILL, (268, 158 + lift, 104, 50), 8.5)
    a.shape(move([(262, 224), (284, 221), (282, 246), (265, 247)], 0, lift), ("#fff1a0", "#e8b21e"), None, 5)          # the gold tooth
    a.brush([(262, 180 + lift), (278, 172 + lift), (296, 178 + lift)], 7)
    a.brush([(222, 164 + lift), (236, 178 + lift), (228, 192 + lift)], 5, "#a65514", (.2, .2))                          # an old crack
    a.brush([(160, 222), (146, 220), (138, 206)], 8)
    if m == "blink":
        shut(a, 142, 148, 40, 38, SLATE[0], .25, seed=4)
    elif m == "hurt":
        spiral(a, 142, 148, 40, 2.4, 5.5, seed=4)
    else:
        eye(a, 142, 148, 40, 40, (13, 4), 7.5, .2 if m == "yell" else .42, 16, SLATE[0], 0 if m == "yell" else .14, 0, seed=4)
    a.brush([(62, 152), (150, 104), (276, 134)], 9, "#2a2733", (1, 1), amp=.2)                                           # the strap
    a.shape(blob([(196, 108), (254, 118), (258, 146), (234, 164), (204, 154), (190, 130)], .8, 3), ("#4a4658", "#2a2733"), (232, 124, 28, 20), 7)
    if m != "hurt":
        a.brush([(92, 118), (130, 100), (178, 124)], 15, "#2f384c", (.4, .7))                                            # half a scowl
    hard_hat(a, m)


def hard_hat(a, m):
    dy = -8 if m == "yell" else 0
    tilt = 12 if m == "hurt" else 0
    put = lambda poly: move(poly, 0, dy, tilt, (166, 96))
    dome = blob([(54, 98), (60, 56), (100, 26), (164, 16), (228, 24), (272, 56), (282, 92), (166, 100)], .8, 4)
    a.shape(put(dome), HARD_HAT, (196, 46 + dy, 104, 58), 8.5)
    a.fill(put(blob([(92, 60), (112, 44), (120, 56), (104, 74)], .5, 3)), "#c98018")                                      # a dent
    for x in (118, 204):
        a.shape(put(tube([(x, 26), (x + 4, 54), (x + 4, 84)], (7, 8, 7))), HARD_HAT[0], None, 5.5)
    brim = blob([(44, 94), (110, 80), (200, 76), (286, 78), (334, 100, 1), (290, 110), (200, 106), (110, 112), (50, 116)], .8, 6)
    a.shape(put(brim), HARD_HAT, (240, 80 + dy, 130, 24), 8.5)
    a.shape(put(ell(164, 62, 27, 25, 0, .8, 3)), STEEL, (170, 56 + dy, 22, 18), 7)                                        # the lamp
    a.shape(put(ell(166, 62, 16, 15)), "#8b8f9c" if m == "hurt" else "#fffbd2", None, 5)


def docker_torso(a):
    torso(a, [(66, 78), (174, 78), (198, 104), (202, 146), (186, 180), (120, 188), (54, 180), (40, 146), (44, 104)], KEY, WORK,
          (148, 118, 88, 80), [(54, 168), (188, 168), (190, 190), (122, 200), (56, 192)],
          [(band(140, 155), STRIP), ([(74, 60), (92, 60), (92, 142), (74, 142)], STRIP), ([(152, 60), (170, 60), (170, 142), (152, 142)], STRIP)])
    a.ink([(122, 92), (124, 182)], 4.5, closed=False)
    a.shape(tube([(66, 82), (96, 102), (124, 106), (152, 100), (176, 82)], (9, 10, 10, 10, 9)), ROPE, (134, 88, 60, 16), 7)
    for x, y in ((80, 93), (97, 101), (115, 105), (133, 105), (150, 100), (165, 90)):
        a.ink([(x - 4, y - 7), (x + 4, y + 7)], 3.6, "#80592c", closed=False, heavy=False)


def docker_arm(a):
    """A bare arm with an anchor on it."""
    sleeve(a, SLATE, 56, 22, 21, None, 4)
    for line in ([(60, 26), (60, 50)], [(53, 33), (67, 33)], [(48, 42), (52, 51), (60, 54), (68, 51), (72, 42)]):
        a.ink(line, 4.5, "#1f2740", closed=False, heavy=False)


def docker_hand(a):
    """The hook of a crane."""
    a.shape(blob([(40, 20), (80, 20), (84, 50), (36, 50)], .6, 3), ("#ffd23c", "#e0941c"), (68, 28, 20, 22), 8)
    hook = tube([(60, 54), (62, 74), (88, 92), (88, 118), (64, 132), (38, 122), (32, 100)], (10, 11, 12, 13, 13, 11, 5))
    a.shape(hook, STEEL, (74, 88, 32, 44), 8)


def docker_thigh(a):
    short(a, WORK, 42, 24, 25)


def docker_foot(a):
    """Rubber boots with steel toes."""
    a.shape(tube([(60, 24), (60, 56)], (14, 15)), ("#ffb02e", "#d9741b"), (68, 38, 14, 50), 8)
    boot(a, ("#3c4358", "#262b3b"), 84, 32, 128, 34, 6, "#ffd23c")


def docker_back(a):
    for rot in (-20, 6, 32):
        f = move(blob([(196, 214), (218, 232), (192, 266), (138, 294), (122, 284, 1), (148, 248)], .6, 3), rot=rot, about=(205, 226))
        tip = move(half(152, 272, -45, False), rot=rot, about=(205, 226))
        a.shape(f, SLATE, (200, 226, 54, 42), 7.5, [(tip, "#20202c")])
