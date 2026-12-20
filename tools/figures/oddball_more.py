"""Oddballs, characters beyond the first ten. They play for either team."""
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
