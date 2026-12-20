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


# ==================== DOCKER, GULL HARBOUR CREW ====================
# The gull in work clothes: hard hat and a hi-vis vest in the team colour with pale reflective strips.
HARD_HAT = ("#ffd23c", "#e0941c")
STRIP = "#f4f7e4"
WORK = ("#5a6478", "#3d4558")


def docker_head(a, m):
    gull.gull_head(a, m, hard_hat)


def hard_hat(a, m):
    dy = -10 if m == "yell" else 0
    tilt = 10 if m == "hurt" else 0
    put = lambda poly: move(poly, 0, dy, tilt, (170, 90))
    dome = blob([(84, 96), (88, 52), (122, 26), (172, 17), (222, 26), (256, 50), (262, 86), (170, 92)], .8, 4)
    a.shape(put(dome), HARD_HAT, (196, 44 + dy, 92, 56), 8)
    a.shape(put(tube([(150, 24), (166, 46), (170, 76)], (9, 10, 9))), HARD_HAT[0], None, 6)     # the ridge
    brim = blob([(74, 92), (130, 78), (200, 72), (268, 74), (322, 94, 1), (280, 104), (200, 98), (130, 104), (80, 112)], .8, 6)
    a.shape(put(brim), HARD_HAT, (230, 74 + dy, 120, 26), 8)


def docker_torso(a):
    torso(a, [(88, 84), (152, 84), (172, 110), (184, 146), (172, 178), (120, 184), (74, 178), (68, 140), (74, 106)], KEY, WORK,
          (142, 120, 62, 72), [(74, 168), (172, 168), (172, 190), (124, 198), (80, 192)],
          [(band(138, 152), STRIP), ([(92, 70), (106, 70), (106, 142), (92, 142)], STRIP), ([(142, 70), (156, 70), (156, 142), (142, 142)], STRIP)])
    a.ink([(124, 90), (126, 178)], 4.5, closed=False)         # the zip


def docker_arm(a):
    sleeve(a, KEY, 54, 19, 22, STRIP)


docker_hand = gull.gull_hand


def docker_thigh(a):
    short(a, WORK, 42, 21, 22)


docker_foot = gull.gull_foot
docker_back = gull.gull_back
